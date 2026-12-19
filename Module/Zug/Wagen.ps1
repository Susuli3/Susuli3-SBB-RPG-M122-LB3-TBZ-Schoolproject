#requires -Version 5.1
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
    [pscustomobject]@{
        Id = [guid]::NewGuid().ToString('N').Substring(0, 8)
        Kind = $Kind
        Decks = $Decks
        Capacity = $capacity
        Passengers = $Passengers
        InvalidTickets = [int][Math]::Floor($Passengers * (Random-Number 5 22) / 100.0)
        Derailed = $false
        RepairProgress = 0
        RepairNeeded = 2
    }
}


# Get-NextTrainEvolution: Berechnet Anzeige und Preis der NÄCHSTEN Zugklasse; nicht zufällig.
function Get-NextTrainEvolution($Train) {
    $category = [string]$Train.Category
    $definition = $script:TrainEvolutions[$category]

    if ($null -eq $definition) {
        return [pscustomobject]@{
            Available = $false
            Cost = 0
            Label = 'Maximal'
            Result = 'Max'
            Description = 'Höchste Klasse bereits erreicht.'
        }
    }

    return [pscustomobject]@{
        Available = $true
        Cost = [int]$definition.Cost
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
        HP = 1
        Energy = 6
        MaxEnergy = 6
        Food = 1
        Money = 0
        Inspector = $Inspector
        InspectorUpgrade = 0
        InspectorCooldown = 0
        SchoolGroups = 0
        VIPGroups = 0
        Guard = $false
        FineTurns = 0
        LastStationTurn = -99
    }
    $train.HP = (Get-Stats $train).MaxHP
    return $train
}


# Derail-Wagon: Markiert einen Wagen als entgleist; er verliert alle passiven Effekte bis zum Wiederanhängen.
function Derail-Wagon($Train, [int]$Index) {
    if ($Index -lt 0 -or $Index -ge @($Train.Wagons).Count) { return $false }
    $wagon = $Train.Wagons[$Index]
    if ($wagon.Derailed) { return $false }
    $wagon.Derailed = $true
    $wagon.RepairProgress = 0
    Clamp-HP $Train
    return $true
}


# Restore-Wagons: Hängt nach dem Kampf alle entgleisten Wagen wieder an und gibt ihre HP-Beiträge zurück.
function Restore-Wagons($Train) {
    $restoredHP = 0
    foreach ($wagon in @($Train.Wagons)) {
        if ($wagon.Derailed) {
            # Ein entgleister Wagen gibt beim Wiederanhaengen seinen HP-Anteil zurueck.
            $wagonDefinition = Get-WagonDefinition ([string]$wagon.Kind)
            $hpMultiplier = 0.0
            if ($null -ne $wagonDefinition) {
                $hpMultiplier = [double]$wagonDefinition.HitPointsPerPassenger
            }
            $restoredHP += [int][Math]::Ceiling($wagon.Passengers * $hpMultiplier)
        }
        $wagon.Derailed = $false
        $wagon.RepairProgress = 0
    }
    $Train.HP = [int]$Train.HP + $restoredHP
    Clamp-HP $Train
}


# Attach-Wagon: Fügt einen gekauften Wagen hinzu und erhöht die HP um den neu gewonnenen MaxHP-Anteil.
function Attach-Wagon($Train, $Wagon) {
    $oldMaximum = (Get-Stats $Train).MaxHP
    $Train.Wagons = @($Train.Wagons) + @($Wagon)
    $newMaximum = (Get-Stats $Train).MaxHP
    $Train.HP = [int]$Train.HP + ($newMaximum - $oldMaximum)
    Clamp-HP $Train
}


# Has-Restaurant: Prüft, ob mindestens ein NICHT entgleister Restaurantwagen vorhanden ist.
function Has-Restaurant($Train) {
    return (@($Train.Wagons | Where-Object { $_.Kind -eq 'Restaurant' -and -not $_.Derailed }).Count -gt 0)
}
