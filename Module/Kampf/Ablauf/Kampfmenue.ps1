#requires -Version 5.1
<#
Kampfmenue.ps1 - Interaktiver Kampfablauf
Steuert Aktionen, Eingabepruefung und den Wechsel der Kampfphasen.

Diese Implementierungsdatei wird von Ablauf.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Battle-Loop: Eine Menüwahl entspricht genau dann einem Spielzug,
# wenn $actionUsed auf $true gesetzt wird. Ungültige Eingaben verbrauchen
# keinen Zug; erst danach folgen Autosave, Prüfung des Kampfendes und Gegnerzug.
# Der getrennte TurnStarted-Wert verhindert doppelte Rundeneffekte nach dem Laden.
function Battle-Loop($Game) {
    while ($null -ne $Game.Battle) {
        $player = $Game.Player
        $enemy = $Game.Battle.Enemy
        $stage = $Game.Route.Stages[$Game.StageIndex]
        Clear-ScreenSafe
        Show-Section ('KAMPF - RUNDE ' + $Game.Battle.Turn)
        Show-Stage $Game
        # Effektive Angriffskraft anzeigen, nicht den unskalierten Rohwert.
        $enemyAttackPercentage = Get-EnemyAttackPercentage ([int]$Game.Level)
        Show-BattleSummary $Game $enemyAttackPercentage
        Show-BattleLogs $Game  # Getrennte und kompakte Spieler-/Gegner-Meldungen
        # Beim Wiederladen nicht doppelt Essen produzieren oder Cooldowns senken.
        # Turn-Start und Enemy-Turn stehen hier, weil sie Rundenphasen steuern.
        if ($Game.Battle.TurnStarted -ne $Game.Battle.Turn) {
            Turn-Start $Game
            $Game.Battle.TurnStarted = $Game.Battle.Turn
            Save-Game $Game
        }
        Show-Subsection 'AKTION WÄHLEN'
        Show-MenuOption '1' 'Angriff'
        Show-MenuOption '2' 'Wagen entgleisen lassen (2 Energie)'
        Show-MenuOption '3' 'Billetkontrolleur einsetzen'
        Show-MenuOption '4' 'Essen verwenden (+20 HP)'
        Show-MenuOption '5' 'Bahnhof-Joker'
        Show-MenuOption '6' 'Verteidigen (nächster Treffer halbiert)'
        Show-MenuOption '7' 'Personengruppe einsetzen (S / V)'
        Show-MenuOption '8' 'Details zu allen Wagen anzeigen'
        Show-MenuOption '0' 'Rückzug'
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
            '0' {
                $message = Action-Retreat $Game
                Say $message
                Add-GameLog $Game $message
                Save-Game $Game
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
            End-Battle $Game
            break
        }
        Say ''
        Show-Subsection 'GEGNERZUG'
        Enemy-Turn $Game
        if ($enemy.HP -le 0 -or $player.HP -le 0) {
            End-Battle $Game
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
