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


# End-Battle: Vergibt die bisherigen Belohnungen bzw. Strafen EINMAL.
# Auch nach einem Neustart darf ein abgeschlossener Kampf nicht erneut
# Geld oder XP vergeben. Das Ergebnis steht zusätzlich im Ereignisprotokoll.
function End-Battle($Game) {
    if ($null -eq $Game.Battle) {
        return
    }

    [void](Update-SaveSchema $Game)
    $player = $Game.Player
    $enemy = $Game.Battle.Enemy

    if ($enemy.HP -le 0) {
        $Game.ReturnToDepot = $false

        # Die etablierten Belohnungen bleiben unverändert.
        $rewardMoney = 35
        $rewardXP = 25
        $player.Money = [int]$player.Money + $rewardMoney
        $Game.XP = [int]$Game.XP + $rewardXP
        $Game.Wins = [int]$Game.Wins + 1

        $message = 'SIEG! +{0} CHF / +{1} XP.' -f $rewardMoney, $rewardXP
        Say $message
        Add-GameLog $Game $message

        # XP ist ein kumulativer Wert. Die Schwellen steigen pro Stufe.
        # Die Schleife behandelt auch künftig grössere XP-Belohnungen korrekt.
        while ([int]$Game.XP -ge ([int]$Game.Level * 50)) {
            $Game.Level = [int]$Game.Level + 1
            $levelMessage = 'STUFENAUFSTIEG! Stufe ' + $Game.Level
            Say $levelMessage
            Add-GameLog $Game $levelMessage
        }

        Restore-Wagons $player
        $Game.StageIndex = [int]$Game.StageIndex + 1
        if ($Game.StageIndex -ge @($Game.Route.Stages).Count) {
            $Game.Ending = 'SIEG: Strecke abgeschlossen!'
            $Game.InRun = $false
            $Game.StageIndex = 0
            Say $Game.Ending
            Add-GameLog $Game $Game.Ending
        }
    }
    else {
        $penalty = 10
        $player.Money = [Math]::Max(0, [int]$player.Money - $penalty)
        $Game.Losses = [int]$Game.Losses + 1
        $Game.InRun = $false
        $Game.StageIndex = 0
        $Game.Ending = 'NIEDERLAGE'

        # Entgleisungen sind nur kampfbedingt; Passagierverluste bleiben.
        Restore-Wagons $player
        # Kein automatisches Heilen nach Niederlage: Depot-Service wählen.
        Set-TrainHealth $player 0
        $Game.ReturnToDepot = $true

        $message = 'NIEDERLAGE! Zurück zum Depot, -{0} CHF.' -f $penalty
        Say $message
        Add-GameLog $Game $message
        Add-GameLog $Game 'Zug fahrunfähig. Im Depot unter Service instand setzen.'
    }

    $Game.Battle = $null
    Save-Game $Game
}
