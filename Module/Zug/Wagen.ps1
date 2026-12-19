#requires -Version 7.6
<#
Wagen.ps1 - Wagen und Zugobjekte
Erstellt Züge/Wagen und verwaltet Entgleisung und Wiederanhängen.

Diese Implementierungsdatei wird von Zug.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# New-Wagon: Erstellt einen Wagen als Objekt: Klasse, Etagen, Kapazität, Passagiere, Ticketstatus und Reparatur.
function New-Wagon([string]$Kind, [int]$Decks = 1, [int]$Passengers = -1) {
    # Fuer bekannte Wagen kommt die Grundkapazitaet aus der Datentabelle.
    # Bei unbekannten Typen bleibt der bisherige Fallback: 0 Plaetze.
    $definition = Get-WagonDefinition $Kind
    $capacityPerDeck = 0
    if ($null -ne $definition) {
        $capacityPerDeck = [int]$definition.CapacityPerDeck
    }
    $capacity = $capacityPerDeck * $Decks
    if ($Passengers -lt 0) { $Passengers = [int][Math]::Floor($capacity * 0.85) }
    $wagon = [pscustomobject]@{
        Id = [guid]::NewGuid().ToString('N').Substring(0, 8)
        Kind = $Kind
        Decks = $Decks
        Capacity = $capacity
        Passengers = $Passengers
        InvalidTickets = [int][Math]::Floor($Passengers * (Get-GameRandomNumber 5 22) / 100.0)
        PersistentInvalidTickets = 0
        Derailed = $false
        RepairProgress = 0
        RepairNeeded = 2
        HP = 0
    }
    $wagon.HP = Get-WagonMaximumHP $wagon
    return $wagon
}


# Get-NextTrainEvolution: Berechnet Anzeige und Preis der NÄCHSTEN Zugklasse; nicht zufällig.
function Get-NextTrainEvolution($Train) {
    $category = [string]$Train.Category
    $definition = $script:TrainEvolutions[$category]

    if ($null -eq $definition) {
        return [pscustomobject]@{
            Available = $false
            Cost = 0
            Label = (Get-GameText 'Wagen.Maximal')
            Result = 'Max'
            Description = (Get-GameText 'Wagen.HochsteKlasseBereitsErreicht')
        }
    }

    return [pscustomobject]@{
        Available = $true
        Cost = [int]$definition.Cost
        MinimumLevel = [int]$definition.MinimumLevel
        MinimumReputation = [int]$definition.MinimumReputation
        MinimumStations = [int]$definition.MinimumStations
        MinimumBosses = [int]$definition.MinimumBosses
        Label = [string]$definition.Label
        Result = [string]$definition.Result
        Description = [string]$definition.Description
        NextCategory = [string]$definition.NextCategory
        NewName = [string]$definition.NewName
        BuyMessage = [string]$definition.BuyMessage
    }
}

# New-Train: Setzt Wagen zu einem Zug zusammen und legt Ressourcen/Startwerte fest.
function New-Train([string]$Name, [string]$Category, [object[]]$Wagons, [bool]$Inspector = $false) {
    $train = [pscustomobject]@{
        Name = $Name
        Category = $Category
        Wagons = @($Wagons)
        OwnedWagons = @()
        HP = 1
        Energy = 6
        MaxEnergy = 6
        Food = 1
        Money = 0
        Inspector = $Inspector
        InspectorUpgrade = 0
        InspectorCooldown = 0
        InspectorUsedSegment = -1
        VIPAbilityCooldown = 0
        ChaosAbilityCooldown = 0
        VIPBoostAttacks = 0
        FirstClassDisruptionAttacks = 0
        SchoolGroups = 0
        VIPGroups = 0
        Guard = $false
        FineTurns = 0
        LastStationTurn = -99
    }
    $train.HP = (Get-Stats $train).MaxHP
    return $train
}


# Derail-Wagon: Ein Wagen verliert bis zum Wiederanhaengen alle Effekte.
function Derail-Wagon($Train, [int]$Index) {
    if ($Index -lt 0 -or $Index -ge @($Train.Wagons).Count) { return $false }
    $wagon = $Train.Wagons[$Index]
    if ($wagon.Derailed) { return $false }
    $wagon.Derailed = $true
    $wagon.HP = 0
    $wagon.RepairProgress = 0
    [void](Sync-TrainHealth $Train)
    return $true
}


# Restore-Wagons: Nach dem Kampf kehren alle entgleisten Wagen zurueck.
# Fahrgastverluste bleiben erhalten. Der Service bietet weitere Reparaturen.
function Restore-Wagons($Train) {
    foreach ($wagon in @($Train.Wagons)) {
        if ($wagon.Derailed) {
            $wagon.Derailed = $false
            $wagon.HP = Get-WagonMaximumHP $wagon
        }
        $wagon.RepairProgress = 0
    }
    [void](Sync-TrainHealth $Train)
}


# Attach-Wagon: Nimmt einen Wagen in die aktive Zugformation auf.
function Attach-Wagon($Train, $Wagon) {
    Initialize-WagonHealth $Wagon
    $Train.Wagons = @($Train.Wagons) + @($Wagon)
    [void](Sync-TrainHealth $Train)
}


# Store-Wagon: Nimmt einen aktiven Wagen in den eigenen Wagenbestand auf.
# Mindestens ein passagiertragender Wagen muss angehaengt bleiben.
function Store-Wagon($Train, [int]$Index) {
    if ($Index -lt 0 -or $Index -ge @($Train.Wagons).Count) { return $false }
    $chosen = $Train.Wagons[$Index]
    $remainingWagons = @()
    for ($wagonIndex = 0; $wagonIndex -lt @($Train.Wagons).Count; $wagonIndex++) {
        if ($wagonIndex -ne $Index) { $remainingWagons += $Train.Wagons[$wagonIndex] }
    }
    if (@($remainingWagons | Where-Object { $_.Kind -in @('First', 'Second') }).Count -lt 1) {
        return $false
    }
    $Train.Wagons = @($remainingWagons)
    $Train.OwnedWagons = @($Train.OwnedWagons) + @($chosen)
    [void](Sync-TrainHealth $Train)
    return $true
}


# Equip-OwnedWagon: Montiert einen zuvor gekauften oder abgenommenen Wagen.
function Get-TrainWagonLimit($Train) {
    switch ([string]$Train.Category) {
        'IC' { return 9 }
        'IR' { return 7 }
        'RE' { return 5 }
        default { return 4 }
    }
}

function Equip-OwnedWagon($Train, [int]$Index) {
    if (@($Train.Wagons).Count -ge (Get-TrainWagonLimit $Train)) { return $false }
    if ($Index -lt 0 -or $Index -ge @($Train.OwnedWagons).Count) { return $false }
    $wagon = $Train.OwnedWagons[$Index]
    $remaining = @()
    for ($wagonIndex = 0; $wagonIndex -lt @($Train.OwnedWagons).Count; $wagonIndex++) {
        if ($wagonIndex -ne $Index) { $remaining += $Train.OwnedWagons[$wagonIndex] }
    }
    $Train.OwnedWagons = @($remaining)
    Attach-Wagon $Train $wagon
    return $true
}


# Move-Wagon: Verschiebt einen Wagen in der aktiven Formation.
function Move-Wagon($Train, [int]$FromIndex, [int]$ToIndex) {
    $count = @($Train.Wagons).Count
    if ($FromIndex -lt 0 -or $FromIndex -ge $count -or
        $ToIndex -lt 0 -or $ToIndex -ge $count) { return $false }
    if ($FromIndex -eq $ToIndex) { return $true }

    $wagon = $Train.Wagons[$FromIndex]
    $ordered = New-Object System.Collections.ArrayList
    foreach ($current in @($Train.Wagons)) { [void]$ordered.Add($current) }
    $ordered.RemoveAt($FromIndex)
    $ordered.Insert($ToIndex, $wagon)
    $Train.Wagons = @($ordered.ToArray())
    return $true
}


# Test-ActiveRestaurant: Prüft, ob mindestens ein NICHT entgleister Restaurantwagen vorhanden ist.
function Test-ActiveRestaurant($Train) {
    return (@($Train.Wagons | Where-Object { $_.Kind -eq 'Restaurant' -and -not $_.Derailed }).Count -gt 0)
}
