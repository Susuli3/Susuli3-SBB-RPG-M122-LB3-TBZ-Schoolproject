#requires -Version 7.6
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
        Say '    Aktive Wagen kämpfen. Lagerwagen musst du erst montieren.'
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
        Show-MenuOption 'H' 'Was ist der Zug-Builder?'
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
            'H' { Show-GameHelp 'Builder'; continue }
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
        Say '    Nach einer Niederlage den Komplettservice [1] wählen.'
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

# Kurze Einführung nur beim ersten Start. Überspringen ist möglich;
# Details bleiben immer über [H] abrufbar.
function Show-FirstJourneyGuide($Game) {
    Clear-ScreenSafe
    Show-Section 'WILLKOMMEN BEI SBB JRPG'
    Say '    Du steuerst einen Zug gegen andere Züge.'
    Say '    Ziel: Gewinne deine erste Fahrt. Danach kannst du deinen Zug ausbauen.'
    Say ''
    Show-MenuOption '1' 'Kurze Einführung (3 Schritte)'
    Show-MenuOption '0' 'Direkt losspielen'
    $answer = Read-Choice '  Start'
    if ($answer -eq '1') {
        Clear-ScreenSafe
        Show-Section 'SCHRITT 1/3 - DEPOT'
        Say '    Dies ist deine Basis. Hier kannst du den Zug kostenlos reparieren.'
        Say '    Für den ersten Kampf brauchst du noch nichts zu kaufen.'
        Pause-Info
        Clear-ScreenSafe
        Show-Section 'SCHRITT 2/3 - KAMPF'
        Say '    Im Kampf sind Angriff [1] und Verteidigung [6] die Grundlagen.'
        Say '    Essen [4] heilt, sofern verfügbar.'
        Say '    Weitere Aktionen findest du unter [A].'
        Pause-Info
        Clear-ScreenSafe
        Show-Section 'SCHRITT 3/3 - FORTSCHRITT'
        Say '    Siege bringen Geld und XP. Shopwagen landen erst im Lager.'
        Say '    Im Zug-Builder montierst du gekaufte Wagen.'
        Say '    In jedem Menü gibt es [0] zurück, häufig auch [H] Hilfe.'
        Pause-Info
    }
    $Game.TutorialSeen = $true
    Save-Game $Game
}

function Depot-Loop($Game) {
    [void](Update-SaveSchema $Game)
    if (-not $Game.TutorialSeen) { Show-FirstJourneyGuide $Game }
    while ($true) {
        [void](Update-SaveSchema $Game)
        Clear-ScreenSafe
        Show-Section 'DEPOT - DEIN AUSGANGSPUNKT'
        Show-QuickTrainSummary $Game.Player
        $nextLevelXP = [int]$Game.Level * 50
        Say ('    Stufe {0} | XP {1}/{2} | Siege {3}' -f
            $Game.Level, $Game.XP, $nextLevelXP, $Game.Wins)
        Say ''
        if ($Game.Player.HP -le 0) {
            Say '    NÄCHSTER SCHRITT: [4] Service - dein Zug muss repariert werden.'
        }
        elseif ($Game.Wins -eq 0) {
            Say '    NÄCHSTER SCHRITT: [1] Erste Fahrt starten.'
        }
        else {
            Say '    TIPP: Fahrt starten oder Wagen im Shop kaufen und montieren.'
        }
        Say ''
        Show-MenuOption '1' 'Fahrt starten / Kampf fortsetzen'
        Show-MenuOption '2' 'Zug verwalten (Wagen montieren, abstellen)'
        Show-MenuOption '3' 'Shop (Wagen und Verbesserungen)'
        Show-MenuOption '4' 'Service (kostenlos reparieren)'
        Show-MenuOption '5' 'Weitere Informationen (Status, Inventar, Spielstand)'
        Show-MenuOption 'H' 'Hilfe / Steuerung'
        Show-MenuOption '0' 'Zum Titelbildschirm'
        Say ''
        $choice = Read-Choice '  Depot'
        switch ($choice) {
            '1' { return 'F' }
            '2' { Builder-Loop $Game }
            '3' { Shop-Loop $Game }
            '4' { Service-Loop $Game }
            '5' {
                if ((Depot-InformationMenu $Game) -eq 'S') { return 'S' }
            }
            'H' { Show-GameHelp 'Depot' }
            '0' { Save-Game $Game; return 'Q' }
            default { Say 'Bitte eine angezeigte Taste eingeben.'; Pause-Info }
        }
    }
}

# Selten benötigte Informationen müssen nicht das Hauptmenü überladen.
function Depot-InformationMenu($Game) {
    while ($true) {
        Clear-ScreenSafe
        Show-Section 'DEPOT - WEITERE INFORMATIONEN'
        Show-MenuOption '1' 'Zugstatus und Strecke (alle Werte)'
        Show-MenuOption '2' 'Inventar und Personal (Erklärungen)'
        Show-MenuOption '3' 'Fortschritt und Reputation'
        Show-MenuOption 'S' 'Anderen Spielstand auswählen'
        Show-MenuOption '0' 'Zurück zum Depot'
        $choice = Read-Choice '  Informationen'
        switch ($choice) {
            '1' {
                Clear-ScreenSafe
                Show-Section 'ZUGSTATUS UND STRECKE'
                Show-Train $Game.Player
                Show-Stage $Game
                Pause-Info
            }
            '2' {
                Clear-ScreenSafe
                Show-Section 'INVENTAR UND PERSONAL'
                Say '    WAGEN: In deinem Zug oder im Lager (Builder).'
                Say '    UPGRADES: Dauerhafte Effekte, keine verwendbaren Gegenstände.'
                Say '    FÄHIGKEITEN: Kommen automatisch von montierten 1./2.-Klasse-Wagen.'
                Say ('    Billetkontrolleur: {0} (ein Einsatz pro Abschnitt)' -f $Game.Player.Inspector)
                Say ('    Markt-Nachschub: {0} | Marktberuhigung: {1}' -f
                    $Game.Economy.CoolingSingle, $Game.Economy.CoolingAll)
                Say '    Lieferantenverträge: unter Shop -> Lieferanten.'
                Pause-Info
            }
            '3' {
                Clear-ScreenSafe
                Show-Section 'FORTSCHRITT'
                Show-InlineFields -Fields @(
                    ('Stufe {0}' -f $Game.Level)
                    ('XP {0}/{1}' -f $Game.XP, ([int]$Game.Level * 50))
                    ('Siege {0}' -f $Game.Wins)
                    ('Niederlagen {0}' -f $Game.Losses)
                    ('Reputation {0}/100' -f $Game.Reputation)
                    ('Region {0}' -f $Game.Region)
                )
                Show-RecentLog $Game
                Pause-Info
            }
            'S' { Save-Game $Game; return 'S' }
            '0' { return }
            default { Say 'Bitte eine angezeigte Taste eingeben.'; Pause-Info }
        }
    }
}
