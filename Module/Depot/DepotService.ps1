#requires -Version 5.1
<#
DepotService.ps1 - Depot-Service und Kaufpruefung
Prueft Kaufkosten und stellt den Zug auf ausdruecklichen Wunsch wieder her.

Diese Implementierungsdatei wird von Depot.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Buy-Item: Kontrolliert das Guthaben und zieht einen Preis nur bei ausreichendem Geld ab.
function Buy-Item($Game, [int]$Cost) {
    if ($Game.Player.Money -lt $Cost) {
        Say ('Zu teuer. Benötigt: CHF ' + $Cost)
        return $false
    }
    $Game.Player.Money -= $Cost
    return $true
}


# Depot-Service: nach Niederlage bewusst ausführen; kein Auto-Heal beim Kampfende.
function Repair-TrainAtDepot($Game) {
    Restore-Wagons $Game.Player
    foreach ($wagon in @($Game.Player.Wagons)) {
        $wagon.Passengers = [int][Math]::Floor($wagon.Capacity * 0.85)
        $wagon.InvalidTickets = [int][Math]::Floor($wagon.Passengers * 0.10)
    }
    $Game.Player.HP = (Get-Stats $Game.Player).MaxHP
    $Game.Player.Energy = $Game.Player.MaxEnergy
    return 'Zug instandgesetzt und Passagiere neu aufgenommen.'
}
