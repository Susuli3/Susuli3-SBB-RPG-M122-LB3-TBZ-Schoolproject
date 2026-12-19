#requires -Version 7.6
<#
Kampfmenue.ps1 - Interaktiver Kampfablauf
Steuert Aktionen, Eingabepruefung und den Wechsel der Kampfphasen.

Diese Implementierungsdatei wird von Ablauf.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>


# Battle-Loop: Eine Menüwahl verbraucht genau dann einen Spielzug,
# wenn $actionUsed auf $true gesetzt wurde. Falsche Eingaben, Details und
# das Speichern/Verlassen über [6] verändern den Rundenstand nicht.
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

        # Die Auswahl kann zwischen Ansichten wechseln, ohne einen Spielzug auszulösen.
        $selection = Read-BattleAction $Game
        $choice = $selection.Action
        $previousPlayerHealth = [int]$player.HP
        $previousEnemyHealth = [int]$enemy.HP
        $previousEnemyDerailments = @($enemy.Wagons | Where-Object { $_.Derailed }).Count
        $actionUsed = $false
        switch ($choice) {
            'Attack' {
                $message = Action-Attack $player $enemy $stage
                Say $message
                Add-GameLog $Game $message
                $actionUsed = $true
            }
            'Inspect' {
                $inspectionReason = Can-Inspect $Game $player
                if (-not $inspectionReason) {
                    $message = Inspector-Check $player $enemy $Game
                    Say $message
                    Add-GameLog $Game $message
                    $actionUsed = $true
                }
                else {
                    Say $inspectionReason
                    Pause-Info
                }
            }
            'Eat' {
                # Zustandsänderung ist in den Regeln; hier nur Wahl und Ausgabe.
                if ($player.Food -gt 0) {
                    $message = Action-Eat $player
                    Say $message
                    Add-GameLog $Game $message
                    $actionUsed = $true
                }
                else {
                    Say (Get-GameText 'Kampfmenue.KeinEssenVorhanden')
                    Pause-Info
                }
            }
            { $_ -in @('StationPassengers','StationRepair') } {
                $stationAction = if ($choice -eq 'StationRepair') { 'R' } else { 'P' }
                $result = Invoke-StationAction $Game $stationAction $selection.WagonIndex
                Say $result.Message
                if ($result.ConsumesTurn) {
                    Add-GameLog $Game $result.Message
                    $actionUsed = $true
                } else { Pause-Info }
            }
            'Defend' {
                $message = Action-Defend $player
                Say $message
                Add-GameLog $Game $message
                $actionUsed = $true
            }
            { $_ -in @('Chaos','VIP') } {
                $type = if ($choice -eq 'Chaos') { 'S' } else { 'V' }
                $result = Invoke-WagonAbility $player $enemy $type
                Say $result.Message
                if ($result.ConsumesTurn) {
                    $Game.Battle.Performance.EffectiveAbilityUses = [int]$Game.Battle.Performance.EffectiveAbilityUses + 1
                    Add-GameLog $Game $result.Message
                    $actionUsed = $true
                }
                else { Pause-Info }
            }
            'Details' {
                Clear-ScreenSafe
                Show-Section (Get-GameText 'Kampfmenue.Details')
                Show-Subsection (Get-GameText 'Kampfmenue.DeinZug')
                Show-Train $player
                Show-Subsection (Get-GameText 'Kampfmenue.Gegner')
                Show-Train $enemy
                Pause-Info
            }
            'SaveExit' {
                # Ein Spielzug wird NICHT verbraucht. Sämtliche Kampfwerte,
                # Gegner, Halte und Countdown stehen bereits im Saveobjekt.
                Add-GameLog $Game (Get-GameText 'Kampfmenue.KampfPausiertUndSpielstandGespeichert')
                Save-Game $Game
                Say (Get-GameText 'Kampfmenue.SpielstandGespeichertDerselbeKampfWirdBeimLaden')
                Pause-Info (Get-GameText 'Kampfmenue.ZumHauptmenuEnter')
                return 'Q'
            }
            'Retreat' {
                $message = Action-Retreat $Game
                Say $message
                Add-GameLog $Game $message
                Save-Game $Game
                Pause-Info (Get-GameText 'Kampfmenue.ZumDepotEnter')
            }
            default {
                Say (Get-GameText 'Kampfmenue.UngultigeEingabeKeinZugVerbraucht')
                Pause-Info
            }
        }
        if ($null -eq $Game.Battle) { break }
        # Ungültige Aktionen kosten keinen Spielzug.
        if (-not $actionUsed) { continue }
        if (@($player.Wagons | Where-Object { $_.Derailed }).Count -gt 0) {
            $Game.Battle.Performance.PlayerDerailOccurred = $true
        }
        Save-Game $Game
        Show-TrainActionAnimation $player -Action $choice
        if (@($enemy.Wagons | Where-Object { $_.Derailed }).Count -gt $previousEnemyDerailments) {
            Show-TrainActionAnimation $enemy -Enemy -Derailment
        }
        Show-HealthTransition (Get-GameText 'Konsole.DeinHp') $previousPlayerHealth ([int]$player.HP) ([int](Get-Stats $player).MaxHP)
        Show-HealthTransition (Get-GameText 'Konsole.GegnerHp') $previousEnemyHealth ([int]$enemy.HP) ([int](Get-Stats $enemy).MaxHP)
        if ($enemy.HP -le 0 -or $player.HP -le 0) {
            Complete-BattleWithSummary $Game
            break
        }
        Say ''
        Show-Subsection (Get-GameText 'Kampfmenue.Gegnerzug')
        $previousPlayerHealth = [int]$player.HP
        $previousEnemyHealth = [int]$enemy.HP
        $previousPlayerDerailments = @($player.Wagons | Where-Object { $_.Derailed }).Count
        Enemy-Turn $Game
        Show-TrainActionAnimation $enemy -Enemy
        if (@($player.Wagons | Where-Object { $_.Derailed }).Count -gt $previousPlayerDerailments) {
            Show-TrainActionAnimation $player -Derailment
        }
        Show-HealthTransition (Get-GameText 'Konsole.DeinHp') $previousPlayerHealth ([int]$player.HP) ([int](Get-Stats $player).MaxHP)
        Show-HealthTransition (Get-GameText 'Konsole.GegnerHp') $previousEnemyHealth ([int]$enemy.HP) ([int](Get-Stats $enemy).MaxHP)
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
