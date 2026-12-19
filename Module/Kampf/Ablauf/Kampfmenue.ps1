#requires -Version 5.1
<#
Kampfmenue.ps1 - Interaktiver Kampfablauf
Steuert Aktionen, Eingabepruefung und den Wechsel der Kampfphasen.

Diese Implementierungsdatei wird von Ablauf.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Complete-BattleWithSummary: Eine sichtbare Ergebnisansicht verhindert,
# dass Siegesmeldungen beim automatischen Depot-Wechsel verschwinden.
# End-Battle bleibt die einzige Funktion, die Belohnungen/Strafen vergibt.
function Complete-BattleWithSummary($Game) {
    $moneyBefore = [int]$Game.Player.Money
    $xpBefore = [int]$Game.XP
    $levelBefore = [int]$Game.Level

    Clear-ScreenSafe
    Show-Section 'KAMPFERGEBNIS'
    End-Battle $Game

    $moneyDifference = [int]$Game.Player.Money - $moneyBefore
    $xpDifference = [int]$Game.XP - $xpBefore
    Say ''
    Show-Subsection 'FORTSCHRITT'
    $moneyDifferenceText = if ($moneyDifference -gt 0) {
        '+' + $moneyDifference
    }
    else {
        [string]$moneyDifference
    }
    Show-InlineFields -Fields @(
        ('Geld: {0} CHF' -f $moneyDifferenceText)
        ('Guthaben: CHF {0}' -f $Game.Player.Money)
    )
    Show-InlineFields -Fields @(
        ('XP: +{0} (gesamt {1})' -f $xpDifference, $Game.XP)
        ('Stufe: {0}' -f $Game.Level)
    )
    if ([int]$Game.Level -gt $levelBefore) {
        Say ('    Neue Stufe erreicht: {0}' -f $Game.Level)
    }
    Say ''
    Pause-Info 'Zum Depot: ENTER'
}


# Battle-Loop: Eine Menüwahl verbraucht genau dann einen Spielzug,
# wenn $actionUsed auf $true gesetzt wurde. Falsche Eingaben, Details und
# das Speichern/Verlassen über [9] verändern den Rundenstand nicht.
# TurnStarted verhindert doppelte Ressourceneffekte nach einem Neustart.
function Battle-Loop($Game) {
    while ($null -ne $Game.Battle) {
        $player = $Game.Player
        $enemy = $Game.Battle.Enemy
        $stage = $Game.Route.Stages[$Game.StageIndex]

        # Auch ein zuvor gespeicherter, bereits beendeter Kampf wird sauber
        # abgerechnet. Der Spieler kann nicht versehentlich erneut angreifen.
        if ($enemy.HP -le 0 -or $player.HP -le 0) {
            Complete-BattleWithSummary $Game
            return
        }

        # Zuerst die Ressourcen der neuen Runde aktualisieren.
        # So sind Essen und Abklingzeiten in der Anzeige nicht veraltet.
        if ($Game.Battle.TurnStarted -ne $Game.Battle.Turn) {
            Turn-Start $Game
            $Game.Battle.TurnStarted = $Game.Battle.Turn
            Save-Game $Game
        }

        Clear-ScreenSafe
        Show-Section ('KAMPF - RUNDE ' + $Game.Battle.Turn)
        Show-Stage $Game
        # Effektive Angriffskraft anzeigen, nicht den unskalierten Rohwert.
        $enemyAttackPercentage = Get-EnemyAttackPercentage ([int]$Game.Level)
        Show-BattleSummary $Game $enemyAttackPercentage
        Show-BattleLogs $Game  # Getrennte und kompakte Spieler-/Gegner-Meldungen
        $inspectorMenuText = if (-not $player.Inspector) {
            'Billetkontrolleur (nicht vorhanden)'
        }
        elseif ($player.InspectorCooldown -gt 0) {
            'Billetkontrolleur (noch {0} Runden)' -f $player.InspectorCooldown
        }
        else {
            'Billetkontrolleur (bereit)'
        }

        $stationMenuText = if (-not $Game.StationUnlocked) {
            'Bahnhof-Joker (gesperrt)'
        }
        elseif (Can-Use-Station $Game) {
            'Bahnhof-Joker (noch nicht bereit)'
        }
        else {
            'Bahnhof-Joker (bereit)'
        }

        Show-Subsection 'AKTION WÄHLEN'
        Show-MenuOption '1' 'Angriff'
        Show-MenuOption '2' 'Wagen entgleisen lassen (2 Energie)'
        Show-MenuOption '3' $inspectorMenuText
        Show-MenuOption '4' 'Essen verwenden (+20 HP)'
        Show-MenuOption '5' $stationMenuText
        Show-MenuOption '6' 'Verteidigen (nächster Treffer halbiert)'
        Show-MenuOption '7' 'Personengruppe einsetzen (S / V)'
        Show-MenuOption '8' 'Details zu allen Wagen anzeigen'
        Show-MenuOption '9' 'Kampf speichern und zum Hauptmenü'
        Show-MenuOption '0' 'Rückzug (Kampf aufgeben)'
        Say ''
        Show-InlineFields -Fields @(
            ('Inventar: Schülergruppen {0}' -f $player.SchoolGroups)
            ('VIP-Gruppen {0}' -f $player.VIPGroups)
            ('Kontrolleur-CD {0}' -f $player.InspectorCooldown)
        )
        Say ''
        $choice = Read-Choice '  Aktion'
        $actionUsed = $false
        switch ($choice) {
            '1' {
                $message = Action-Attack $player $enemy $stage
                Say $message
                Add-GameLog $Game $message
                $actionUsed = $true
            }
            '2' {
                $target = Read-Choice 'Gegner-Wagennummer'
                if ($target -match '^\d+$') {
                    $index = [int]$target - 1
                    if ($player.Energy -ge 2 -and
                        $index -ge 0 -and $index -lt @($enemy.Wagons).Count -and
                        -not $enemy.Wagons[$index].Derailed) {
                        $message = Action-Derail $player $enemy $index
                        Say $message
                        Add-GameLog $Game $message
                        $actionUsed = $true
                    }
                    else {
                        Say 'Nicht genug Energie oder ungültiger/entgleister Wagen.'
                        Pause-Info
                    }
                }
                else {
                    Say 'Bitte eine gültige Gegner-Wagennummer eingeben.'
                    Pause-Info
                }
            }
            '3' {
                if ($player.Inspector -and $player.InspectorCooldown -eq 0) {
                    $message = Inspector-Check $player $enemy
                    Say $message
                    Add-GameLog $Game $message
                    $actionUsed = $true
                }
                else {
                    Say 'Kontrolleur nicht bereit.'
                    Pause-Info
                    Pause-Info
                }
            }
            '4' {
                # Zustandsänderung ist in den Regeln; hier nur Wahl und Ausgabe.
                if ($player.Food -gt 0) {
                    $message = Action-Eat $player
                    Say $message
                    Add-GameLog $Game $message
                    $actionUsed = $true
                }
                else {
                    Say 'Kein Essen vorhanden.'
                    Pause-Info
                }
            }
            '5' {
                $reason = Can-Use-Station $Game
                if ($reason) {
                    Say $reason
                    Pause-Info
                }
                else {
                    Clear-ScreenSafe
                    Show-Section 'BAHNHOF-JOKER'
                    Show-Stage $Game
                    Show-MenuOption 'P' 'Passagiere aufnehmen (+12, bis 125% pro Wagen)'
                    Show-MenuOption 'E' 'Energie vollständig auffüllen'
                    Show-MenuOption 'R' 'Entgleisten Wagen schrittweise wieder anhängen'
                    Say ''
                    $option = Read-Choice '  Bahnhofaktion'
                    $index = -1
                    if ($option -eq 'R') {
                        Show-Train $player
                        $answer = Read-Choice 'Eigene Wagennummer'
                        if ($answer -match '^\d+$') { $index = [int]$answer - 1 }
                    }
                    $result = Invoke-StationAction $Game $option $index
                    Say $result.Message
                    if ($result.ConsumesTurn) {
                        Add-GameLog $Game $result.Message
                        $actionUsed = $true
                    }
                    else {
                        Pause-Info
                    }
                }
            }
            '6' {
                $message = Action-Defend $player
                Say $message
                Add-GameLog $Game $message
                $actionUsed = $true
            }
            '7' {
                Clear-ScreenSafe
                Show-Section 'PERSONENGRUPPEN'
                Show-MenuOption 'S' (Person-ItemDescription 'S')
                Show-MenuOption 'V' (Person-ItemDescription 'V')
                Say ''
                $type = Read-Choice '  Personengruppe'
                $result = Invoke-PassengerItemAction $player $type
                Say $result.Message
                if ($result.ConsumesTurn) {
                    Add-GameLog $Game $result.Message
                    $actionUsed = $true
                }
                else {
                    Pause-Info
                }
            }
            '8' {
                Clear-ScreenSafe
                Show-Section 'DETAILS'
                Show-Subsection 'DEIN ZUG'
                Show-Train $player
                Show-Subsection 'GEGNER'
                Show-Train $enemy
                Pause-Info
            }
            '9' {
                # Ein Spielzug wird NICHT verbraucht. Sämtliche Kampfwerte,
                # Gegner, Halte und Countdown stehen bereits im Saveobjekt.
                Add-GameLog $Game 'Kampf pausiert und Spielstand gespeichert.'
                Save-Game $Game
                Say 'Spielstand gespeichert. Derselbe Kampf wird beim Laden fortgesetzt.'
                Pause-Info 'Zum Hauptmenü: ENTER'
                return 'Q'
            }
            '0' {
                $message = Action-Retreat $Game
                Say $message
                Add-GameLog $Game $message
                Save-Game $Game
                Pause-Info 'Zum Depot: ENTER'
            }
            default {
                Say 'Ungültige Eingabe; kein Zug verbraucht.'
                Pause-Info
            }
        }
        if ($null -eq $Game.Battle) { break }
        # Ungültige Aktionen kosten keinen Spielzug.
        if (-not $actionUsed) { continue }
        Save-Game $Game
        if ($enemy.HP -le 0 -or $player.HP -le 0) {
            Complete-BattleWithSummary $Game
            break
        }
        Say ''
        Show-Subsection 'GEGNERZUG'
        Enemy-Turn $Game
        if ($enemy.HP -le 0 -or $player.HP -le 0) {
            Complete-BattleWithSummary $Game
            break
        }
        # Ankunft und Haltefenster erst nach beiden Aktionen fortschreiben.
        # Invalides Menueverhalten laesst diesen Countdown unveraendert.
        $arrivalMessage = Advance-JourneyTurn $Game
        if ($arrivalMessage) {
            Say $arrivalMessage
            Add-GameLog $Game $arrivalMessage
        }
        $Game.Battle.Turn++
        Save-Game $Game
    }
}
