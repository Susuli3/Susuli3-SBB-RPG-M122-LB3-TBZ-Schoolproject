#requires -Version 5.1
<#
FahrplanAPI.ps1 - Live-Fahrplandaten
Fragt Verbindungen ab und faellt bei Fehlern auf die Offline-Strecke zurueck.

Diese Implementierungsdatei wird von Strecke.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# API-Konfiguration: Quelle/Ziel gehören zum Strecken-Modul.
function Set-RouteEndpoints([string]$From, [string]$To) {
    if ([string]::IsNullOrWhiteSpace($From) -or [string]::IsNullOrWhiteSpace($To)) {
        throw 'Start und Ziel sind erforderlich.'
    }
    $script:From = $From
    $script:To = $To
}


# Get-Route: API zuerst, Offline-Fallback bei Fehler oder unbrauchbarer Antwort.
# Die Live-Verbindung wird auf drei spielbare Streckenabschnitte vereinfacht.
# Auslastung und Formation sind nicht als exakte Personenzahlen zu verstehen.
function Get-Route([bool]$ForceOffline) {
    if ($ForceOffline) {
        # Ausdrücklich ohne API starten. Der Grund bleibt im Savefile sichtbar.
        $offlineRoute = Offline-Route
        $offlineRoute.Source = 'OFFLINE / SIMULIERT (manuell)'
        return $offlineRoute
    }
    try {
        $url = 'https://transport.opendata.ch/v1/connections?from=' +
            [uri]::EscapeDataString($script:From) + '&to=' +
            [uri]::EscapeDataString($script:To) + '&limit=3'
        $data = Invoke-RestMethod -Uri $url -Method Get -TimeoutSec 10 -ErrorAction Stop
        $found = $null
        foreach ($connection in @($data.connections)) {
            foreach ($section in @($connection.sections)) {
                if ($null -ne $section.journey -and [string]$section.journey.category -match '^(S|R|RE|IR|IC|EC|ICE|TGV)') {
                    $found = [pscustomobject]@{
                        Connection = $connection
                        Section = $section
                    }
                    break
                }
            }
            if ($null -ne $found) { break }
        }
        if ($null -eq $found) { throw 'Keine Zugverbindung in der Antwort.' }
        $journey = $found.Section.journey
        $category = [string]$journey.category
        if ([string]::IsNullOrWhiteSpace($category)) { $category = 'IR' }
        $delay = 0
        if ($null -ne $found.Section.departure -and $null -ne $found.Section.departure.delay) {
            $delay = [Math]::Max(0, [int]$found.Section.departure.delay)
        }
        $occupancy = 0
        if ($null -ne $journey.capacity2nd) {
            $occupancy = [int]$journey.capacity2nd
        }
        if ($occupancy -lt 0) { $occupancy = 0 }
        $stationNames = @()
        foreach ($stop in @($journey.passList)) {
            if ($null -ne $stop.station -and -not [string]::IsNullOrWhiteSpace([string]$stop.station.name)) {
                $stationNames += [string]$stop.station.name
            }
        }
        if (@($stationNames).Count -lt 2) {
            $stationNames = @([string]$found.Section.departure.station.name, [string]$found.Section.arrival.station.name)
        }
        $firstStation = [string]$stationNames[0]
        $lastStation = [string]$stationNames[@($stationNames).Count - 1]
        $middleStation = [string]$stationNames[[int][Math]::Floor((@($stationNames).Count - 1) / 2)]
        $stages = @(
            (New-Stage ($firstStation + ' (Bahnhof)') $true $delay $occupancy $false),
            (New-Stage ('Freie Strecke: ' + $firstStation + ' - ' + $middleStation) $false $delay $occupancy $false),
            (New-Stage ($lastStation + ' (Bahnhof)') $true $delay $occupancy $false)
        )
        return [pscustomobject]@{
            Source = 'ECHT: Transport API (Stops, Verspätung, Auslastungsstufe)'
            Category = $category
            Formation = @()
            FormationSource = 'SIMULIERT'
            Stages = $stages
        }
    }
    catch {
        Say ('[API] Fahrplan nicht verfügbar: ' + $_.Exception.Message)
        Say '[API] Offline-Strecke wird verwendet.'
        # Ein Fallback ist anders als ein gewollter Offline-Start.
        # Source ist Teil der gespeicherten Route und bleibt nach dem Neustart erhalten.
        $offlineRoute = Offline-Route
        $offlineRoute.Source = 'OFFLINE / SIMULIERT (API-Fallback)'
        return $offlineRoute
    }
}
