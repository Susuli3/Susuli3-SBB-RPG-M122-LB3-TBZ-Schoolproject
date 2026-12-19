#requires -Version 7.6
<#
FahrplanAPI.ps1 - Fahrplanabfrage und Umrechnung in Halte-Snapshots.

Nur beim Erzeugen einer neuen Route wird HTTP verwendet. Der gesamte
Halteplan wird gespeichert, damit Pausieren und Laden keine neue Live-Abfrage
brauchen. Verschiedene Zugabschnitte einer Verbindung werden zusammengefuehrt.
#>

function Set-RouteEndpoints([string]$From, [string]$To) {
    if ([string]::IsNullOrWhiteSpace($From) -or [string]::IsNullOrWhiteSpace($To)) {
        throw (Get-GameText 'FahrplanAPI.StartUndZielSindErforderlich')
    }
    $script:From = $From
    $script:To = $To
}

# Liest nur Zwischenhalte INNERHALB eines benutzten Zugabschnitts.
# Einige API-Antworten enthalten die gesamte Linie des Zuges, auch ausserhalb
# der angefragten Verbindung. Start- und Zielbahnhof begrenzen die Auswahl.
function Get-SectionCheckpoints($Section) {
    $departure = $Section.departure
    $arrival = $Section.arrival
    if ($null -eq $departure -or $null -eq $arrival) { return @() }

    $startName = [string]$departure.station.name
    $endName = [string]$arrival.station.name
    if ([string]::IsNullOrWhiteSpace($startName) -or
        [string]::IsNullOrWhiteSpace($endName)) { return @() }

    $passList = @($Section.journey.passList | Where-Object {
        $null -ne $_ -and $null -ne $_.station -and
        -not [string]::IsNullOrWhiteSpace([string]$_.station.name)
    })

    $startIndex = -1
    $endIndex = -1
    for ($index = 0; $index -lt $passList.Count; $index++) {
        $name = [string]$passList[$index].station.name
        if ($startIndex -lt 0 -and $name -eq $startName) {
            $startIndex = $index
        }
        elseif ($startIndex -ge 0 -and $name -eq $endName) {
            $endIndex = $index
            break
        }
    }

    if ($startIndex -ge 0 -and $endIndex -gt $startIndex) {
        # Explizite Schleife statt verschachteltem Index-Ausdruck: gut
        # nachvollziehbar und sicher unter Windows PowerShell 5.1.
        $checkpoints = @()
        for ($index = $startIndex; $index -le $endIndex; $index++) {
            $checkpoint = $passList[$index]
            # Reine Durchfahrtspunkte ohne Ankunfts- oder Abfahrtszeit
            # sind keine garantierten Passagierhalte fuer den Joker.
            if ($index -ne $startIndex -and $index -ne $endIndex -and
                -not $checkpoint.arrival -and -not $checkpoint.departure) {
                continue
            }
            $checkpoints += $checkpoint
        }
        # Abschnittszeiten sind fuer die gewuenschten Endpunkte verlaesslicher.
        $checkpoints[0] = $departure
        $checkpoints[$checkpoints.Count - 1] = $arrival
        return $checkpoints
    }

    return @($departure, $arrival)
}

# Reine Datenkonvertierung, ohne Netzwerk. Auch mit Test-API-Antworten nutzbar.
function Convert-ConnectionToJourneyRoute($Connection) {
    $checkpoints = New-Object 'System.Collections.Generic.List[object]'
    $firstCategory = ''
    $firstDelay = 0
    $firstOccupancy = 0

    foreach ($section in @($Connection.sections)) {
        if ($null -eq $section -or $null -eq $section.journey) { continue }
        $category = [string]$section.journey.category
        if ($category -notmatch '^(S|R|RE|IR|IC|EC|ICE|TGV)') { continue }

        if ([string]::IsNullOrWhiteSpace($firstCategory)) {
            $firstCategory = $category
            if ($null -ne $section.departure.delay) {
                $firstDelay = [Math]::Max(0, [int]$section.departure.delay)
            }
            if ($null -ne $section.journey.capacity2nd) {
                $firstOccupancy = [Math]::Max(0, [int]$section.journey.capacity2nd)
            }
        }

        foreach ($checkpoint in @(Get-SectionCheckpoints $section)) {
            $name = [string]$checkpoint.station.name
            if ([string]::IsNullOrWhiteSpace($name)) { continue }

            # Verbindungen mit Umstieg duerfen denselben Bahnhof nicht doppelt
            # direkt hintereinander zaehlen.
            if ($checkpoints.Count -gt 0 -and
                [string]$checkpoints[$checkpoints.Count - 1].station.name -eq $name) {
                # Beim Umstieg hat der erste Abschnitt die Ankunftszeit,
                # der zweite die Abfahrtszeit. Beide Werte erhalten.
                $previous = $checkpoints[$checkpoints.Count - 1]
                $combinedArrival = if ($previous.arrival) {
                    [string]$previous.arrival
                } else { [string]$checkpoint.arrival }
                $combinedDeparture = if ($checkpoint.departure) {
                    [string]$checkpoint.departure
                } else { [string]$previous.departure }

                $checkpoints[$checkpoints.Count - 1] = [pscustomobject]@{
                    station = $previous.station
                    arrival = $combinedArrival
                    departure = $combinedDeparture
                }
                continue
            }
            $checkpoints.Add($checkpoint)
        }
    }

    if ($checkpoints.Count -lt 2) {
        throw (Get-GameText 'FahrplanAPI.KeineVerwertbareZugfahrtMitMindestensZweiHalten')
    }

    $stops = @()
    $previousDeparture = ''
    for ($index = 0; $index -lt $checkpoints.Count; $index++) {
        $checkpoint = $checkpoints[$index]
        $arrival = [string]$checkpoint.arrival
        $departure = [string]$checkpoint.departure
        $turns = 0
        if ($index -gt 0) {
            $turns = Get-StopTurnInterval $previousDeparture $arrival
        }
        $stops += New-JourneyStop ([string]$checkpoint.station.name) $arrival $departure $turns
        $previousDeparture = if ($departure) { $departure } else { $arrival }
    }

    $route = New-JourneyRoute `
        'ECHT: Transport API (Fahrplan-Snapshot)' `
        $firstCategory $stops $firstDelay $firstOccupancy $false

    # Die Formation API erwartet den Betriebstag der Verbindung,
    # nicht immer den Tag, an dem das Spiel gestartet wird.
    $departureTime = Convert-StopTime ([string]$stops[0].Departure)
    if ($null -ne $departureTime) {
        $route.OperationDate = $departureTime.ToString('yyyy-MM-dd')
    }
    return $route
}

# Ein Netzaufruf pro ausgewähltem Bahnhofspaar. Kurzlebiger Cache im Speicher.
$script:TimetableCache = @{}
function Get-TimetableJourney {
    param([string]$From,[string]$To)
    if ($script:CacheRevision -ne $script:DisplaySession.CacheRevision) {
        $script:TimetableCache.Clear()
        $script:CacheRevision = $script:DisplaySession.CacheRevision
    }
    $key = "$From|$To" 
    if ($script:TimetableCache.ContainsKey($key)) {
        $entry = $script:TimetableCache[$key]
        if ((Get-Date) -lt $entry.Expires) {
            $copy = $entry.Route | ConvertTo-Json -Depth 24 | ConvertFrom-Json -DateKind String
            $copy.Source = 'CACHE: Transport API (Fahrplan-Snapshot)'
            return $copy
        }
        $script:TimetableCache.Remove($key)
    }
    $url = 'https://transport.opendata.ch/v1/connections?from=' +
        [uri]::EscapeDataString($From) + '&to=' + [uri]::EscapeDataString($To) + '&limit=3'
    $response = Invoke-RestMethod -Uri $url -Method Get -TimeoutSec ([int]($script:Prefs.Timeout -split ' ')[0]) -ErrorAction Stop
    foreach ($connection in @($response.connections)) {
        try {
            # Die API kann Busse und Fusswege liefern. Die Karte erlaubt Zugfahrten.
            $legs = @($connection.sections | Where-Object { $null -ne $_ })
            if (@($legs | Where-Object { $null -eq $_.journey -or [string]$_.journey.category -notmatch '^(S|R|RE|IR|IC|EC|ICE|TGV)' }).Count) { continue }
            $route = Convert-ConnectionToJourneyRoute $connection
            if ($route.JourneyStops[0].Name -ne $From -or $route.JourneyStops[-1].Name -ne $To) { continue }
            if ($script:Prefs.Cache -ne 'Aus') {
                $minutes = [int]($script:Prefs.Cache -split ' ')[0]
                $script:TimetableCache[$key] = @{
                    Expires = (Get-Date).AddMinutes($minutes)
                    Route = ($route | ConvertTo-Json -Depth 24 | ConvertFrom-Json -DateKind String)
                }
            }
            return $route
        }
        catch { continue }
    }
    throw (Get-GameText 'FahrplanAPI.KeinePassendeZugverbindungInDerApiAntwort')
}

# Kompatibler Einstieg für Spielstart und Kommandozeilenparameter.
function Get-Route([bool]$ForceOffline) {
    if ($ForceOffline) {
        $route = New-OfflineJourneyRoute
        $route.Source = 'OFFLINE / SIMULIERT (manuell)'
        return $route
    }
    try { return (Get-TimetableJourney $script:From $script:To) }
    catch {
        Write-GameMessage ((Get-GameText 'FahrplanAPI.ApiFahrplanNichtVerfugbar') + $_.Exception.Message)
        Write-GameMessage (Get-GameText 'FahrplanAPI.ApiOfflineStreckeWirdVerwendet')
        $route = New-OfflineJourneyRoute
        $route.Source = 'OFFLINE / SIMULIERT (API-Fallback)'
        return $route
    }
}
