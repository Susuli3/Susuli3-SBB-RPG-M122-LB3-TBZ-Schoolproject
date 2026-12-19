#requires -Version 5.1
<#
FahrplanAPI.ps1 - Live-Fahrplan, Offline-Daten und Gegnerformationen. Nur hier gibt es HTTP-Aufrufe.
Diese Datei wird nur von Strecke.psm1 geladen. Nicht direkt starten.
#>

# API-Konfiguration: Quelle/Ziel gehören zum Strecken-Modul.
function Set-RouteEndpoints([string]$From, [string]$To) {
    if ([string]::IsNullOrWhiteSpace($From) -or [string]::IsNullOrWhiteSpace($To)) { throw 'Start und Ziel sind erforderlich.' }
    $script:From = $From
    $script:To = $To
}


# Get-Route: Versucht echte Verbindungen abzurufen; falls nicht möglich, nimmt es die Offline-Strecke.
function Get-Route([bool]$ForceOffline) {
    if ($ForceOffline) { return (Offline-Route) }
    try {
        $url = 'https://transport.opendata.ch/v1/connections?from=' + [uri]::EscapeDataString($script:From) + '&to=' + [uri]::EscapeDataString($script:To) + '&limit=3'
        $data = Invoke-RestMethod -Uri $url -Method Get -TimeoutSec 10 -ErrorAction Stop
        $found = $null
        foreach ($con in @($data.connections)) {
            foreach ($section in @($con.sections)) {
                if ($null -ne $section.journey -and [string]$section.journey.category -match '^(S|R|RE|IR|IC|EC|ICE|TGV)') {
                    $found = [pscustomobject]@{ Connection = $con; Section = $section }; break
                }
            }
            if ($null -ne $found) { break }
        }
        if ($null -eq $found) { throw 'Keine Zugverbindung in der Antwort.' }
        $journey = $found.Section.journey
        $category = [string]$journey.category
        if ([string]::IsNullOrWhiteSpace($category)) { $category = 'IR' }
        $d = 0
        if ($null -ne $found.Section.departure -and $null -ne $found.Section.departure.delay) { $d = [Math]::Max(0, [int]$found.Section.departure.delay) }
        $occupancy = 0
        if ($null -ne $journey.capacity2nd) { $occupancy = [int]$journey.capacity2nd }
        if ($occupancy -lt 0) { $occupancy = 0 }
        $names = @()
        foreach ($stop in @($journey.passList)) {
            if ($null -ne $stop.station -and -not [string]::IsNullOrWhiteSpace([string]$stop.station.name)) { $names += [string]$stop.station.name }
        }
        if (@($names).Count -lt 2) {
            $names = @([string]$found.Section.departure.station.name, [string]$found.Section.arrival.station.name)
        }
        $first = [string]$names[0]
        $last = [string]$names[@($names).Count - 1]
        $middle = [string]$names[[int][Math]::Floor((@($names).Count - 1) / 2)]
        $stages = @(
            (New-Stage ($first + ' (Bahnhof)') $true $d $occupancy $false),
            (New-Stage ('Freie Strecke: ' + $first + ' - ' + $middle) $false $d $occupancy $false),
            (New-Stage ($last + ' (Bahnhof)') $true $d $occupancy $false)
        )
        return [pscustomobject]@{ Source = 'ECHT: Transport API (Stops, Verspätung, Auslastungsstufe)'; Category = $category; Formation = @(); FormationSource = 'SIMULIERT'; Stages = $stages }
    }
    catch {
        Say ('[API] Fahrplan nicht verfügbar: ' + $_.Exception.Message)
        Say '[API] Offline-Strecke wird verwendet.'
        return (Offline-Route)
    }
}

