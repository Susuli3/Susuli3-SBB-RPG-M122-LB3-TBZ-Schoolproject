#requires -Version 7.6
<#
DepotService.ps1 - Depot-Service und Kaufpruefung
Prueft Kaufkosten und stellt den Zug auf ausdruecklichen Wunsch wieder her.

Diese Implementierungsdatei wird von Depot.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Buy-Item: Kontrolliert das Guthaben und zieht einen Preis nur bei ausreichendem Geld ab.
function Buy-Item($Game, [int]$Cost) {
    if ($Game.Player.Money -lt $Cost) {
        Say ((Get-GameText 'DepotService.ZuTeuerBenotigtChf') + $Cost)
        return $false
    }
    $Game.Player.Money -= $Cost
    return $true
}


# Depot-Service: jede Leistung ist kostenlos und explizit waehlbar.
# Derailed = false erst nach Service oder automatischer Kampf-Rueckkehr.
function Repair-TrainAtDepot($Game) {
    $train = $Game.Player
    foreach ($wagon in @($train.Wagons)) {
        $wagon.Passengers = [int][Math]::Floor($wagon.Capacity * 0.85)
        $wagon.InvalidTickets = [int][Math]::Floor($wagon.Passengers * 0.10)
        $wagon.PersistentInvalidTickets = 0
        $wagon.Derailed = $false
        $wagon.RepairProgress = 0
        $wagon.HP = Get-WagonMaximumHP $wagon
    }
    [void](Sync-TrainHealth $train)
    $train.Energy = $train.MaxEnergy
    return (Get-GameText 'DepotService.ZugInstandgesetztUndPassagiereNeuAufgenommen')
}

function Repair-WagonsAtDepot($Game) {
    foreach ($wagon in @($Game.Player.Wagons)) {
        $wagon.Derailed = $false
        $wagon.RepairProgress = 0
        $wagon.HP = Get-WagonMaximumHP $wagon
    }
    [void](Sync-TrainHealth $Game.Player)
    return (Get-GameText 'DepotService.AlleWagenRepariertUndWiederAngehangt')
}

function Refill-PassengersAtDepot($Game) {
    foreach ($wagon in @($Game.Player.Wagons)) {
        $oldMaximum = Get-WagonMaximumHP $wagon
        $wagon.Passengers = [int][Math]::Floor($wagon.Capacity * 0.85)
        $wagon.InvalidTickets = [int][Math]::Floor($wagon.Passengers * 0.10)
        $wagon.PersistentInvalidTickets = 0
        if (-not $wagon.Derailed) {
            Update-WagonPassengerHealth $Game.Player $wagon $oldMaximum
        }
    }
    [void](Sync-TrainHealth $Game.Player)
    return (Get-GameText 'DepotService.PassagiereAufStandardbelegungAufgefullt')
}

function Refill-EnergyAtDepot($Game) {
    $Game.Player.Energy = $Game.Player.MaxEnergy
    return (Get-GameText 'DepotService.EnergieVollstandigAufgefullt')
}
