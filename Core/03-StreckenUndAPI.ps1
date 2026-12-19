#requires -Version 5.1
<#
STRECKEN, OFFLINE-DATEN, FAHRPLAN-API UND GEGNER
Die externe API gibt Informationen über reale Züge und Halte zurück.
Das Spiel wandelt sie in vereinfachte 3-Stage-Kämpfe um.
Bei Verbindungsfehlern wird automatisch eine Offline-Route verwendet.
#>

# New-Stage: Erstellt ein einzelnes Strecken-Objekt mit Station/Verspätung/Belegung/Baustelle.
function New-Stage([string]$Name, [bool]$Station, [int]$Delay, [int]$Occupancy, [bool]$Construction) {
    [pscustomobject]@{ Name = $Name; Station = $Station; Delay = $Delay; Occupancy = $Occupancy; Construction = $Construction }
}

# Offline-Route: Liefert drei bewusst simulierte Etappen, die ohne Internet testbar sind.
function Offline-Route {
    [pscustomobject]@{
        Source = 'OFFLINE / SIMULIERT'; Category = 'IR'; Formation = @(); FormationSource = 'SIMULIERT'
        Stages = @(
            (New-Stage 'Zürich HB (Bahnhof)' $true 2 2 $false),
            (New-Stage 'Freie Strecke (Baustelle)' $false 5 3 $true),
            (New-Stage 'Olten (Bahnhof)' $true 0 1 $false)
        )
    }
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

# Get-FormationTypes: Experimenteller Adapter für reale Zugformationen mit Token; erkennt nur explizite Klassenangaben.
function Get-FormationTypes([string]$Key, [string]$TrainNumber, [string]$Evu) {
    # Die Formation API erwartet eine echte ZUGnummer, keine Liniennummer.
    # Unbekannte Fahrzeugklassen werden ignoriert, nicht geraten.
    if ([string]::IsNullOrWhiteSpace($Key) -or $TrainNumber -notmatch '^\d{3,6}$') { return @() }
    try {
        $today = Get-Date -Format 'yyyy-MM-dd'
        $url = 'https://api.opentransportdata.swiss/formation/v2/formations_vehicle_based?evu=' + [uri]::EscapeDataString($Evu) + '&operationDate=' + $today + '&trainNumber=' + $TrainNumber
        $json = Invoke-RestMethod -Uri $url -Headers @{ Authorization = ('Bearer ' + $Key) } -TimeoutSec 10 -Method Get
        $types = @()
        foreach ($formation in @($json.formations)) {
            foreach ($vehicle in @($formation.formationVehicles)) {
                if ($null -eq $vehicle) { continue }
                $properties = $vehicle.vehicleProperties
                if ($null -eq $properties) { continue }
                # Nur klar benannte Wagenklassen erkennen; Modellcodes reichen nicht.
                $raw = ($properties | ConvertTo-Json -Depth 8 -Compress)
                if ($raw -match '(?i)restaurant|speisewagen|"WR"') { $types += 'Restaurant' }
                elseif ($raw -match '(?i)first.?class|1\.klasse|"class"\s*:\s*"1"') { $types += 'First' }
                elseif ($raw -match '(?i)second.?class|2\.klasse|"class"\s*:\s*"2"') { $types += 'Second' }
            }
        }
        return @($types | Select-Object -First 5)
    }
    catch {
        Say ('[Formation API] Keine nutzbare Formation: ' + $_.Exception.Message)
        return @()
    }
}

# New-Enemy: Baut Gegnerwagen aus echten erkannten Formationsdaten oder aus Klassenvorlagen zusammen.
function New-Enemy($Game) {
    $cat = [string]$Game.Route.Category
    $kinds = @()
    if (@($Game.Route.Formation).Count -gt 0) {
        $kinds = @($Game.Route.Formation)
    }
    else {
        switch -Regex ($cat) {
            '^S'  { $kinds = @('Second','Second','First'); break }
            '^IR' { $kinds = @('Second','First','Restaurant'); break }
            '^IC' { $kinds = @('First','Second','Restaurant','First'); break }
            default { $kinds = @('Second','First','Restaurant') }
        }
    }
    $wagons = @()
    foreach ($kind in $kinds) {
        $w = New-Wagon $kind
        # Passagieranzahl ist simuliert; die Auslastungsstufe ist nur grob.
        if ($w.Kind -eq 'Second' -and $w.Capacity -gt 0 -and [int]$Game.Route.Stages[$Game.StageIndex].Occupancy -ge 3) {
            $w.Passengers = [int][Math]::Ceiling($w.Capacity * 1.1)
        }
        $wagons += $w
    }
    $enemy = New-Train ('Gegner-' + $cat) $cat $wagons $true
    $enemy.Money = 60

    # Balancing: Bisher griff die KI nur etwa in jeder zweiten Runde an.
    # Der Gegner soll Schaden ähnlich dem Spieler verursachen, ohne seine
    # echten/erzeugten Wagen oder Passagierzahlen künstlich zu verändern.
    # Die Skalierung wird beim Start jedes Kampfs einmal berechnet.
    $spielerAngriff = [Math]::Max(1, (Get-Stats $Game.Player).Attack)
    $basisAngriff = [Math]::Max(1, (Get-Stats $enemy).Attack)
    $fortschritt = [Math]::Max(0, ([int]$Game.Level - 1))
    $strecke = [Math]::Max(0, [int]$Game.StageIndex)
    $zielAngriff = $spielerAngriff * (1.25 + 0.04 * [Math]::Min($fortschritt, 10) + 0.06 * [Math]::Min($strecke, 5))
    # Der Faktor ist auf 0.90..2.25 begrenzt: Upgrades bleiben wertvoll.
    $enemy.AttackMultiplier = [Math]::Min(2.25, [Math]::Max(0.90, $zielAngriff / $basisAngriff))
    return $enemy
}
