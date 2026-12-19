#requires -Version 7.6
# Interaktive Steuerung: Phase lesen, ggf. Aktion wählen, Ergebnis anzeigen.
# Die Kampfphasen und die Regeln besitzen keine interaktive Eingabe.
function Start-BattleLoop {
    [CmdletBinding()]
    param ([Parameter(Mandatory)] [ValidateNotNull()] [Alias('Game')] [pscustomobject] $GameState)

    [void](Update-SaveSchema $GameState)
    while ($null -ne $GameState.Battle) {
        if (Test-BattleFinished $GameState) {
            Complete-BattleWithSummary $GameState
            return
        }
        switch ($GameState.Battle.Phase) {
            'RoundStart' { Initialize-BattleRound $GameState }
            'AwaitingPlayer' {
                $selection = Read-BattleAction $GameState
                switch ($selection.Action) {
                    'Details' {
                        Clear-ScreenSafe
                        Show-Section (Get-GameText 'Kampfmenue.Details')
                        Show-Subsection (Get-GameText 'Kampfmenue.DeinZug')
                        Show-Train $GameState.Player
                        Show-Subsection (Get-GameText 'Kampfmenue.Gegner')
                        Show-Train $GameState.Battle.Enemy
                        Wait-GameConfirmation
                    }
                    'SaveExit' {
                        Add-GameLog $GameState (Get-GameText 'Kampfmenue.KampfPausiertUndSpielstandGespeichert')
                        Save-Game $GameState
                        Write-GameMessage (Get-GameText 'Kampfmenue.SpielstandGespeichertDerselbeKampfWirdBeimLaden')
                        Wait-GameConfirmation (Get-GameText 'Kampfmenue.ZumHauptmenuEnter')
                        return 'Q'
                    }
                    'Retreat' {
                        $message = Stop-BattleRetreat $GameState
                        Add-GameLog $GameState $message
                        Save-Game $GameState
                        Write-GameMessage $message
                        Wait-GameConfirmation (Get-GameText 'Kampfmenue.ZumDepotEnter')
                    }
                    default {
                        $result = Submit-BattlePlayerAction -GameState $GameState `
                            -Action $selection.Action -WagonIndex $selection.WagonIndex
                        Show-BattleActionResult $GameState $result
                        if (-not $result.ConsumesTurn) { Wait-GameConfirmation }
                    }
                }
            }
            'EnemyPending' {
                $result = Invoke-PendingEnemyTurn $GameState
                Show-BattleActionResult $GameState $result
            }
            'RoundEnd' {
                $arrivalMessage = Complete-BattleRound $GameState
                if ($arrivalMessage) { Write-GameMessage $arrivalMessage }
            }
            'Completed' { throw 'Abgeschlossener Kampf ohne Sieg oder Niederlage.' }
            default { throw "Unbekannte Kampfphase: $($GameState.Battle.Phase)" }
        }
    }
}
