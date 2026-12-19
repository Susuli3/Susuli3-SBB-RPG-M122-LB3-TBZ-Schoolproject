#requires -Version 5.1
<#
KampfstartUndEnde.ps1 - Kampfbeginn und Kampfende
Vergibt Belohnungen/Strafen und setzt den nachfolgenden Spielzustand.

Diese Implementierungsdatei wird von Regeln.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Begin-Battle: Erstellt den Gegner, setzt turnbezogene Werte zurück und autospeichert den Kampf.
function Begin-Battle($Game) {
    [void](Update-SaveSchema $Game)
    $enemy = New-Enemy $Game
    $Game.Player.LastStationTurn = -99
    $Game.Player.Guard = $false
    $Game.Battle = [pscustomobject]@{
        Enemy = $enemy
        Turn = 1
        TurnStarted = 0
        BattleLog = @()
        Journey = (New-BattleJourney $Game.Route)
    }
    # Gegner-Meldungen gelten nur für den aktuellen Kampf.
    $Game.EnemyEventLog = @()
    Add-GameLog $Game ('Neuer Kampf gegen ' + $enemy.Name + ' gestartet.')
    Save-Game $Game
}


# End-Battle: Gibt Belohnung oder Niederlagenstrafe, repariert temporäre Entgleisungen und speichert.
function End-Battle($Game) {
    [void](Update-SaveSchema $Game)
    $p = $Game.Player
    $e = $Game.Battle.Enemy
    if ($e.HP -le 0) {
        $Game.ReturnToDepot = $false
        Say 'SIEG! +35 CHF / +25 XP.'
        $p.Money = [int]$p.Money + 35
        $Game.XP = [int]$Game.XP + 25
        $Game.Wins = [int]$Game.Wins + 1
        if ($Game.XP -ge $Game.Level * 50) {
            $Game.Level++
            Say ('STUFENAUFSTIEG! Stufe ' + $Game.Level)
        }
        Restore-Wagons $p
        $Game.StageIndex++
        if ($Game.StageIndex -ge @($Game.Route.Stages).Count) {
            $Game.Ending = 'SIEG: Strecke abgeschlossen!'
            $Game.InRun = $false
            $Game.StageIndex = 0
            Say $Game.Ending
        }
    }
    else {
        Say 'NIEDERLAGE! Zurück zum Depot, -10 CHF.'
        $p.Money = [Math]::Max(0, [int]$p.Money - 10)
        $Game.Losses++
        $Game.InRun = $false
        $Game.StageIndex = 0
        $Game.Ending = 'NIEDERLAGE'
        # Entgleisungen sind nur für den Kampf gültig: Wagen sind im Depot
        # wieder angebracht. Fahrgäste kommen dadurch NICHT zurück.
        Restore-Wagons $p
        # Die HP bleiben nach einer Niederlage bei 0. Der Spieler entscheidet
        # im Depot selbst, wann er die kostenlose Wiederherstellung verwendet.
        # Wichtig: Ohne Passagiere ist MaxHP/ATK weiter nur 1 (kein Bug).
        Set-TrainHealth $p 0
        # Der Launcher öffnet nach dem Kampf automatisch das Depot.
        # Das Flag wird gespeichert, damit es einen Neustart übersteht.
        $Game.ReturnToDepot = $true
        Add-GameLog $Game 'Niederlage: Zug fahrunfähig. Im Depot unter Service instand setzen.'
    }
    $Game.Battle = $null
    Save-Game $Game
}
