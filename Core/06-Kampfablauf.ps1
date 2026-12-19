#requires -Version 5.1
<#
INTERAKTIVER KAMPF (CLI)
Die Turn-Schleife zeigt Status/Aktionen, liest eine Wahl und führt sie aus.
Der Kern rechnet die Effekte in 05-Kampfregeln.ps1.
Nach einer Zugaktion und nach dem Gegnerzug wird automatisch gespeichert.
#>

# Battle-Loop: Die CLI-Zugschleife verbindet Menüauswahl und Regel-Funktionen. Kein Zweitkampfcode.
function Battle-Loop($Game) {
    while ($null -ne $Game.Battle) {
        $p = $Game.Player; $e = $Game.Battle.Enemy
        $stage = $Game.Route.Stages[$Game.StageIndex]
        Clear-ScreenSafe
        Show-Section ('KAMPF - RUNDE ' + $Game.Battle.Turn)
        Show-Stage $Game
        Show-BattleSummary $Game
        Show-BattleLogs $Game  # Getrennte und kompakte Spieler-/Gegner-Meldungen
        # Beim Wiederladen nicht doppelt Essen produzieren oder Cooldowns senken.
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
        Say ('    Inventar: Schülergruppen {0} | VIP-Gruppen {1} | Kontrolleur-CD {2}' -f $p.SchoolGroups,$p.VIPGroups,$p.InspectorCooldown)
        Say ''
        $choice = Read-Choice '  Aktion'
        $used = $false
        switch ($choice) {
            '1' { $msg = Action-Attack $p $e $stage; Say $msg; Add-GameLog $Game $msg; $used = $true }
            '2' {
                $target = Read-Choice 'Gegner-Wagennummer'
                if ($target -match '^\d+$') {
                    $index = [int]$target - 1
                    if ($p.Energy -ge 2 -and $index -ge 0 -and $index -lt @($e.Wagons).Count -and -not $e.Wagons[$index].Derailed) { $msg = Action-Derail $p $e $index; Say $msg; Add-GameLog $Game $msg; $used = $true }
                    else { Say 'Nicht genug Energie oder ungültiger/entgleister Wagen.'; Pause-Info }
                }
            }
            '3' {
                if ($p.Inspector -and $p.InspectorCooldown -eq 0) { $msg = Inspector-Check $p $e; Say $msg; Add-GameLog $Game $msg; $used = $true }
                else { Say 'Kontrolleur nicht bereit.'; Pause-Info }
            }
            '4' {
                if ($p.Food -gt 0) { $p.Food--; $p.HP = Limit ([int]$p.HP + 20) 0 (Get-Stats $p).MaxHP; $msg = 'Essen: +20 HP (bis Maximum).'; Say $msg; Add-GameLog $Game $msg; $used = $true }
                else { Say 'Kein Essen vorhanden.'; Pause-Info }
            }
            '5' {
                $reason = Can-Use-Station $Game
                if ($reason) { Say $reason; Pause-Info }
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
                        Show-Train $p
                        $answer = Read-Choice 'Eigene Wagennummer'
                        if ($answer -match '^\d+$') { $index = [int]$answer - 1 }
                    }
                    $result = Use-Station $Game $option $index
                    Say $result
                    if ($result -like 'Bahnhof:*') { Add-GameLog $Game $result; $used = $true } else { Pause-Info }
                }
            }
            '6' { $p.Guard = $true; $msg = 'Defensive Haltung: nächster Treffer halbiert.'; Say $msg; Add-GameLog $Game $msg; $used = $true }
            '7' {
                Clear-ScreenSafe
                Show-Section 'PERSONENGRUPPEN'
                Say ('    [S] Schülergruppe   - ' + (Person-ItemDescription 'S'))
                Say ('    [V] VIP-Gruppe      - ' + (Person-ItemDescription 'V'))
                Say ''
                $type = Read-Choice '  Personengruppe'
                $result = Use-PassengerItem $p $type
                Say $result
                if ($result -like 'Personen-Item:*') { Add-GameLog $Game $result; $used = $true } else { Pause-Info }
            }
            '8' { Clear-ScreenSafe; Show-Section 'DETAILS'; Show-Subsection 'DEIN ZUG'; Show-Train $p; Show-Subsection 'GEGNER'; Show-Train $e; Pause-Info }
            '0' {
                $msg = 'Rückzug: Kampf ohne Belohnung abgebrochen.'
                Say $msg
                Add-GameLog $Game $msg
                Restore-Wagons $p
                $Game.Battle = $null
                $Game.InRun = $false
                $Game.StageIndex = 0
                Save-Game $Game
            }
            default { Say 'Ungültige Eingabe; kein Zug verbraucht.'; Pause-Info }
        }
        if ($null -eq $Game.Battle) { break }
        # Ungültige Aktionen kosten keinen Spielzug.
        if (-not $used) { continue }
        Save-Game $Game
        if ($e.HP -le 0 -or $p.HP -le 0) { End-Battle $Game; break }
        Say ''
        Show-Subsection 'GEGNERZUG'
        Enemy-Turn $Game
        if ($e.HP -le 0 -or $p.HP -le 0) { End-Battle $Game; break }
        $Game.Battle.Turn++
        Save-Game $Game
    }
}
