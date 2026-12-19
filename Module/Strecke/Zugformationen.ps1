#requires -Version 7.6
<#
Zugformationen.ps1 - Formationsdaten und Gegner
Erkennt Wagenklassen aus Formationsdaten oder erstellt Vorlagengegner.

Diese Implementierungsdatei wird von Strecke.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Get-FormationTypes: Experimenteller Adapter für reale Zugformationen mit Token; erkennt nur explizite Klassenangaben.
# Die v2-API liefert die Reihenfolge unter formationVehicles[].position
# und Klassensitzplaetze unter vehicleProperties.number1class/number2class.
# Einzelne Fahrzeugtypen ohne solche Angaben duerfen NICHT geraten werden.
function Convert-FormationResponseToTypes($Response) {
    $vehicles = @()
    $sourceOrder = 0
    foreach ($formation in @($Response.formations)) {
        foreach ($vehicle in @($formation.formationVehicles)) {
            if ($null -eq $vehicle -or $null -eq $vehicle.vehicleProperties) {
                continue
            }
            $position = if ($null -ne $vehicle.position) { [int]$vehicle.position } else { 99999 }
            $identity = [string]$vehicle.vehicleIdentifier.evn
            if ([string]::IsNullOrWhiteSpace($identity)) {
                # Kein deduplizierbarer Wagen: innerhalb einer Formation
                # die Originalposition nutzen, sonst die Eingangsreihenfolge.
                $identity = 'position-' + $position + '-index-' + $sourceOrder
            }

            $vehicles += [pscustomobject]@{
                Position   = $position
                Order      = $sourceOrder
                Identity   = $identity
                Properties = $vehicle.vehicleProperties
            }
            $sourceOrder++
        }
        # Formationen koennen entlang derselben Linie wechseln. Nicht
        # Fahrzeuge verschiedener Formations-Zustaende zusammenmischen.
        if ($vehicles.Count -gt 0) { break }
    }

    $seen = @{}
    $kinds = @()
    foreach ($vehicle in @($vehicles | Sort-Object Position, Order)) {
        if ($seen.ContainsKey($vehicle.Identity)) { continue }
        $seen[$vehicle.Identity] = $true

        $properties = $vehicle.Properties
        $restaurantPlaces = [int]$properties.numberRestaurantSpace
        $firstSeats = [int]$properties.number1class
        $secondSeats = [int]$properties.number2class

        # Diese drei Felder sind in der offiziellen v2-Struktur dokumentiert.
        # Ein gemischter Wagen wird auf die ueberwiegende Klasse abgebildet.
        $kind = ''
        if ($restaurantPlaces -gt 0) {
            $kind = 'Restaurant'
        }
        elseif ($firstSeats -gt 0 -and $firstSeats -ge $secondSeats) {
            $kind = 'First'
        }
        elseif ($secondSeats -gt 0) {
            $kind = 'Second'
        }

        if ($kind) { $kinds += $kind }
        # Die maximale Gegnergroesse aus v0.7 bleibt bestehen.
        if ($kinds.Count -ge 5) { break }
    }
    # Ein Gegner ohne Personenwagen waere nicht kaempfbar. Fuer diesen Fall
    # lieber die bewaehrte, simulierte Zugvorlage verwenden.
    if (@($kinds | Where-Object { $_ -in @('First', 'Second') }).Count -eq 0) {
        return @()
    }
    return @($kinds)
}

function Get-FormationTypes(
    [string]$Key,
    [string]$TrainNumber,
    [string]$Evu,
    [string]$OperationDate = ''
) {
    # Die Liniennummer des Fahrplans ist NICHT sicher die echte Zugnummer.
    # Darum nur eine explizit mitgeteilte Zugnummer akzeptieren.
    if ([string]::IsNullOrWhiteSpace($Key) -or $TrainNumber -notmatch '^\d{3,6}$') {
        return @()
    }
    if ([string]::IsNullOrWhiteSpace($OperationDate)) {
        $OperationDate = Get-Date -Format 'yyyy-MM-dd'
    }
    try {
        $url = 'https://api.opentransportdata.swiss/formation/v2/formations_vehicle_based?evu=' +
            [uri]::EscapeDataString($Evu) + '&operationDate=' +
            [uri]::EscapeDataString($OperationDate) + '&trainNumber=' +
            [uri]::EscapeDataString($TrainNumber)

        $response = Invoke-RestMethod -Uri $url -Headers @{
            Authorization = ('Bearer ' + $Key)
        } -TimeoutSec ([int]($script:Prefs.Timeout -split ' ')[0]) -Method Get -ErrorAction Stop

        return @(Convert-FormationResponseToTypes $response)
    }
    catch {
        Write-GameMessage ((Get-GameText 'Zugformationen.FormationApiKeineNutzbareFormation') + $_.Exception.Message)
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
    # Die Region bestimmt das Ausbauprofil. Ein Rückweg ins Mittelland bleibt leichter.
    if (@($Game.Route.Formation).Count -eq 0) {
        if ($Game.Region -eq 'Alpenraum') { $wagons += New-Wagon 'Second' }
        if ($Game.Region -eq 'Ostschweiz') { $wagons += New-Wagon 'Second' 2; $wagons += New-Wagon 'First' 2 }
    }
    $enemy = New-Train ('Gegner-' + $category) $category $wagons $true
    $enemy | Add-Member -NotePropertyName TraktionLevel -NotePropertyValue $(switch ($Game.Region) { 'Alpenraum' { 2 }; 'Ostschweiz' { 4 }; default { 0 } }) -Force
    $enemy.Money = 60
    return $enemy
}
