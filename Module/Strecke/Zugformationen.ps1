#requires -Version 5.1
<#
Zugformationen.ps1 - Formationsdaten und Gegner
Erkennt Wagenklassen aus Formationsdaten oder erstellt Vorlagengegner.

Diese Implementierungsdatei wird von Strecke.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Get-FormationTypes: Experimenteller Adapter für reale Zugformationen mit Token; erkennt nur explizite Klassenangaben.
function Get-FormationTypes([string]$Key, [string]$TrainNumber, [string]$Evu) {
    # Die Formation API erwartet eine echte ZUGnummer, keine Liniennummer.
    # Unbekannte Fahrzeugklassen werden ignoriert, nicht geraten.
    if ([string]::IsNullOrWhiteSpace($Key) -or $TrainNumber -notmatch '^\d{3,6}$') {
        return @()
    }
    try {
        $today = Get-Date -Format 'yyyy-MM-dd'
        $url = 'https://api.opentransportdata.swiss/formation/v2/formations_vehicle_based?evu=' +
            [uri]::EscapeDataString($Evu) + '&operationDate=' + $today +
            '&trainNumber=' + $TrainNumber
        $json = Invoke-RestMethod -Uri $url -Headers @{
            Authorization = ('Bearer ' + $Key)
        } -TimeoutSec 10 -Method Get
        $types = @()
        foreach ($formation in @($json.formations)) {
            foreach ($vehicle in @($formation.formationVehicles)) {
                if ($null -eq $vehicle) { continue }
                $properties = $vehicle.vehicleProperties
                if ($null -eq $properties) { continue }
                # Nur klar benannte Wagenklassen erkennen; Modellcodes reichen nicht.
                $raw = ($properties | ConvertTo-Json -Depth 8 -Compress)
                if ($raw -match '(?i)restaurant|speisewagen|"WR"') {
                    $types += 'Restaurant'
                }
                elseif ($raw -match '(?i)first.?class|1\.klasse|"class"\s*:\s*"1"') {
                    $types += 'First'
                }
                elseif ($raw -match '(?i)second.?class|2\.klasse|"class"\s*:\s*"2"') {
                    $types += 'Second'
                }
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
    $category = [string]$Game.Route.Category
    $kinds = @()
    if (@($Game.Route.Formation).Count -gt 0) {
        $kinds = @($Game.Route.Formation)
    }
    else {
        # Die Reihenfolge der Kategoriepruefung entspricht dem bisherigen switch -Regex.
        if ($category -match '^S') {
            $kinds = @($script:EnemyFormations.S)
        }
        elseif ($category -match '^IR') {
            $kinds = @($script:EnemyFormations.IR)
        }
        elseif ($category -match '^IC') {
            $kinds = @($script:EnemyFormations.IC)
        }
        else {
            $kinds = @($script:EnemyFormations.Default)
        }
    }
    $wagons = @()
    foreach ($kind in $kinds) {
        $wagon = New-Wagon $kind
        # Passagieranzahl ist simuliert; die Auslastungsstufe ist nur grob.
        if ($wagon.Kind -eq 'Second' -and $wagon.Capacity -gt 0 -and [int]$Game.Route.Stages[$Game.StageIndex].Occupancy -ge 3) {
            $wagon.Passengers = [int][Math]::Ceiling($wagon.Capacity * 1.1)
        }
        $wagons += $wagon
    }
    $enemy = New-Train ('Gegner-' + $category) $category $wagons $true
    $enemy.Money = 60
    return $enemy
}
