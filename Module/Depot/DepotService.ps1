#requires -Version 5.1
<#
DepotService.ps1 - Shop, Upgrades, manuelle Recovery und Depot-Bildschirm.
Diese Datei wird nur von Depot.psm1 geladen. Nicht direkt starten.
#>

# Buy-Item: Kontrolliert das Guthaben und zieht einen Preis nur bei ausreichendem Geld ab.
function Buy-Item($Game, [int]$Cost) {
    if ($Game.Player.Money -lt $Cost) { Say ('Zu teuer. Benötigt: CHF ' + $Cost); return $false }
    $Game.Player.Money -= $Cost
    return $true
}


# Depot-Service: nach Niederlage bewusst ausführen; kein Auto-Heal beim Kampfende.
function Repair-TrainAtDepot($Game) {
    Restore-Wagons $Game.Player
    foreach ($w in @($Game.Player.Wagons)) {
        $w.Passengers = [int][Math]::Floor($w.Capacity * 0.85)
        $w.InvalidTickets = [int][Math]::Floor($w.Passengers * 0.10)
    }
    $Game.Player.HP = (Get-Stats $Game.Player).MaxHP
    $Game.Player.Energy = $Game.Player.MaxEnergy
    return 'Zug instandgesetzt und Passagiere neu aufgenommen.'
}

