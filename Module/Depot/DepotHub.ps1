#requires -Version 5.1
<#
DepotHub.ps1 - Depot als zentrale Spielumgebung.

Nach dem Laden befindet sich der Spieler im Depot, NICHT im Shop.
Der Zug bleibt in allen Depot-Unteransichten sichtbar. Der Builder verwaltet
montierte und gekaufte (noch nicht montierte) Wagen getrennt.

Die Rueckgabe von Depot-Loop steuert den Launcher:
  'F' = Fahrtmenue, 'S' = anderen Spielstand waehlen,
  'Q' = zum Titelbildschirm zurueck.
#>

function Show-OwnedWagons($Train) {
    Show-Subsection 'WAGENBESTAND (NICHT MONTIERT)'
    if (@($Train.OwnedWagons).Count -eq 0) {
        Say '    Noch keine abmontierten oder neu gekauften Wagen.'
        return
    }
    $number = 1
    foreach ($wagon in @($Train.OwnedWagons)) {
        Show-InlineFields -Fields @(
            ('[{0}] {1}' -f $number, (Get-WagonLabel $wagon))
            ('Passagiere {0}/{1}' -f $wagon.Passengers, $wagon.Capacity)
            ('Wagen-HP {0}/{1}' -f $wagon.HP, (Get-WagonMaximumHP $wagon))
        )
        $number++
    }
}

function Builder-Loop($Game) {
    while ($true) {
        Clear-ScreenSafe
        Show-Section 'DEPOT - ZUG-BUILDER'
        Show-DepotTrainSummary $Game.Player
        Show-OwnedWagons $Game.Player
        Show-InlineFields -Fields @(
            ('Aktive Wagen {0}/{1}' -f @($Game.Player.Wagons).Count, (Get-TrainWagonLimit $Game.Player))
        )
        Say ''
        Show-MenuOption '1' 'Wagen aus dem Bestand montieren'
        Show-MenuOption '2' 'Montierten Wagen in den Bestand abstellen'
        Show-MenuOption '3' 'Wagen umpositionieren (Reihenfolge bestimmt Trefferziel)'
        Show-MenuOption '4' 'Abgestellten Wagen zum Rücknahmepreis verkaufen'
        Show-MenuOption '0' 'Zurück zum Depot'
        Say ''
        $choice = Read-Choice '  Builder'
        $message = ''

        switch ($choice) {
            '1' {
                if (@($Game.Player.OwnedWagons).Count -eq 0) {
                    Say 'Der Wagenbestand ist leer. Neue Wagen gibt es im Shop.'
                    Pause-Info
                    continue
                }
                $answer = Read-Choice 'Bestandsnummer zum Montieren'
                if ($answer -match '^\d+$' -and
                    (Equip-OwnedWagon $Game.Player ([int]$answer - 1))) {
                    $message = 'Wagen montiert.'
                }
                else { Say 'Ungültige Bestandsnummer.'; Pause-Info }
            }
            '2' {
                $answer = Read-Choice 'Montierte Wagennummer zum Abstellen'
                if ($answer -match '^\d+$' -and
                    (Store-Wagon $Game.Player ([int]$answer - 1))) {
                    $message = 'Wagen in den Bestand gestellt.'
                }
                else {
                    Say 'Ungültige Nummer oder letzter Personenwagen des Zuges.'
                    Pause-Info
                }
            }
            '3' {
                $from = Read-Choice 'Bisherige Wagennummer'
                $to = Read-Choice 'Neue Position (1 = vorne)'
                if ($from -match '^\d+$' -and $to -match '^\d+$' -and
                    (Move-Wagon $Game.Player ([int]$from - 1) ([int]$to - 1))) {
                    $message = 'Wagenreihenfolge aktualisiert.'
                }
                else { Say 'Ungültige Position.'; Pause-Info }
            }
            '4' {
                if (@($Game.Player.OwnedWagons).Count -eq 0) {
                    Say 'Keine Wagen im Lager.'
                    Pause-Info
                    continue
                }
                $answer = Read-Choice 'Bestandsnummer zum Verkaufen'
                if ($answer -match '^\d+$' -and [int]$answer -ge 1 -and
                    [int]$answer -le @($Game.Player.OwnedWagons).Count) {
                    $wagon = $Game.Player.OwnedWagons[[int]$answer - 1]
                    $definition = Get-WagonDefinition ([string]$wagon.Kind)
                    $resale = Complete-WagonResale $Game ([int]$answer - 1) `
                        ([int]$definition.Price) 65
                    $message = 'Wagen verkauft: +' + $resale + ' CHF.'
                }
                else { Say 'Ungültige Bestandsnummer.'; Pause-Info }
            }
            '0' { return }
            default { Say 'Ungültige Eingabe.'; Pause-Info }
        }

        if ($message) {
            Add-GameLog $Game $message
            Save-Game $Game
            Say $message
            Pause-Info
        }
    }
}

function Service-Loop($Game) {
    while ($true) {
        Clear-ScreenSafe
        Show-Section 'DEPOT - SERVICE (GRATIS)'
        Show-DepotTrainSummary $Game.Player
        Say ''
        Show-MenuOption '1' 'Komplettservice: Wagen, Passagiere und Energie'
        Show-MenuOption '2' 'Wagen reparieren und wieder anhängen'
        Show-MenuOption '3' 'Passagiere auf Standardbelegung auffüllen'
        Show-MenuOption '4' 'Energie auffüllen'
        Show-MenuOption '0' 'Zurück zum Depot'
        Say ''
        $choice = Read-Choice '  Service'
        $message = ''
        switch ($choice) {
            '1' { $message = Repair-TrainAtDepot $Game }
            '2' { $message = Repair-WagonsAtDepot $Game }
            '3' { $message = Refill-PassengersAtDepot $Game }
            '4' { $message = Refill-EnergyAtDepot $Game }
            '0' { return }
            default { Say 'Ungültige Eingabe.'; Pause-Info }
        }
        if ($message) {
            Say $message
            Add-GameLog $Game $message
            Save-Game $Game
            Pause-Info
        }
    }
}

function Depot-Loop($Game) {
    while ($true) {
        [void](Update-SaveSchema $Game)
        Clear-ScreenSafe
        Show-Section 'DEPOT - DEINE WERKSTATT'
        Show-DepotTrainSummary $Game.Player
        # XP ist kumulativ. Der nächste Stufenaufstieg liegt bei
        # Stufe * 50 XP. Fortschritt bleibt auch nach dem Neustart sichtbar.
        $nextLevelXP = [int]$Game.Level * 50
        Show-InlineFields -Fields @(
            ('Stufe {0}' -f $Game.Level)
            ('XP {0}/{1}' -f $Game.XP, $nextLevelXP)
            ('Siege {0}' -f $Game.Wins)
            ('Niederlagen {0}' -f $Game.Losses)
            ('Reputation {0}/100' -f $Game.Reputation)
            ('Region {0}' -f $Game.Region)
        )
        Show-RecentLog $Game
        Say ''
        Show-MenuOption '1' 'Zug-Builder (Wagenbestand und Reihenfolge)'
        Show-MenuOption '2' 'Shop (Wagen, Upgrades, Markt und Verträge)'
        Show-MenuOption '3' 'Service (Wagen, HP, Passagiere und Energie)'
        Show-MenuOption '4' 'Zugstatus und aktuelle Strecke'
        Show-MenuOption '5' 'Inventar und Personal'
        Show-MenuOption '6' 'Fahrt / Kampf auswählen'
        Show-MenuOption 'S' 'Spielstand wechseln'
        Show-MenuOption '0' 'Zurück zum Hauptmenü'
        Say ''
        $choice = Read-Choice '  Depot'
        switch ($choice) {
            '1' { Builder-Loop $Game }
            '2' { Shop-Loop $Game }
            '3' { Service-Loop $Game }
            '4' {
                Clear-ScreenSafe
                Show-Section 'ZUGSTATUS UND STRECKE'
                Show-Train $Game.Player
                Show-Stage $Game
                Pause-Info
            }
            '5' {
                Clear-ScreenSafe
                Show-Section 'INVENTAR UND PERSONAL'
                Show-DepotTrainSummary $Game.Player
                Show-InlineFields -Fields @(
                    ('1. Klasse: VIP-Sponsoring ab 4 Personen')
                    ('2. Klasse: Klassenchaos ab 6 Personen')
                    ('Billetkontrolleur: {0}' -f $Game.Player.Inspector)
                    ('Ein Einsatz je Fahrtabschnitt')
                    ('Marktbeute: {0} Nachschub, {1} Marktberuhigung' -f
                        $Game.Economy.CoolingSingle, $Game.Economy.CoolingAll)
                )
                Pause-Info
            }
            '6' { return 'F' }
            'S' { Save-Game $Game; return 'S' }
            '0' { Save-Game $Game; return 'Q' }
            default { Say 'Ungültige Eingabe.'; Pause-Info }
        }
    }
}
