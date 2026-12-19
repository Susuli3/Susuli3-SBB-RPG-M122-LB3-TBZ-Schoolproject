#requires -Version 7.6
# Übersetzt eine geprüfte Aktions-ID in die bestehenden Kampfregeln.
# Keine Eingabe, keine Animation, keine Speicherung in dieser Funktion.
# Die Regeln liefern ein einheitliches Resultat; die Phasensteuerung entscheidet anschliessend über Speicherung und Gegnerzug.
function Invoke-PlayerBattleAction {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [ValidateNotNull()] [pscustomobject] $GameState,
        [Parameter(Mandatory)] [ValidateSet('Attack', 'Defend', 'Eat', 'Inspect', 'Chaos', 'VIP', 'StationPassengers', 'StationRepair')] [string] $Action,
        [int] $WagonIndex = -1
    )

    $playerTrain = $GameState.Player
    $enemyTrain = $GameState.Battle.Enemy
    $routeStage = $GameState.Route.Stages[$GameState.StageIndex]
    $before = Get-BattleVisualSnapshot $GameState
    $success = $true
    $consumesTurn = $true
    $message = ''

    switch ($Action) {
        'Attack' { $message = Invoke-TrainAttack $playerTrain $enemyTrain $routeStage -BattleRound $GameState.Battle.Turn }
        'Defend' { $message = Invoke-TrainDefense $playerTrain }
        'Eat' {
            if ($playerTrain.Food -gt 0 -and [int]$playerTrain.HealingCooldown -eq 0) {
                $message = Invoke-TrainHealing $playerTrain
            } else {
                $message = if ($playerTrain.HealingCooldown -gt 0) { 'Restaurant bereitet die nächste Mahlzeit vor.' } else { Get-GameText 'Kampfmenue.KeinEssenVorhanden' }
                $success = $false
                $consumesTurn = $false
            }
        }
        'Inspect' {
            $inspectionReason = Get-TicketInspectionBlockReason $GameState $playerTrain
            if ($inspectionReason) {
                $message = $inspectionReason
                $success = $false
                $consumesTurn = $false
            } else {
                $message = Invoke-TicketInspection $playerTrain $enemyTrain $GameState
            }
        }
        { $_ -in @('StationPassengers', 'StationRepair') } {
            $stationAction = if ($Action -eq 'StationRepair') { 'R' } else { 'P' }
            $ruleResult = Invoke-StationAction $GameState $stationAction $WagonIndex
            $success = $ruleResult.Success
            $consumesTurn = $ruleResult.ConsumesTurn
            $message = $ruleResult.Message
        }
        { $_ -in @('Chaos', 'VIP') } {
            $abilityType = if ($Action -eq 'Chaos') { 'S' } else { 'V' }
            $ruleResult = Invoke-WagonAbility $playerTrain $enemyTrain $abilityType
            $success = $ruleResult.Success
            $consumesTurn = $ruleResult.ConsumesTurn
            $message = $ruleResult.Message
            if ($consumesTurn) {
                $GameState.Battle.Performance.EffectiveAbilityUses = [int]$GameState.Battle.Performance.EffectiveAbilityUses + 1
            }
        }
    }

    $after = Get-BattleVisualSnapshot $GameState
    return (New-BattleActionResult -Action $Action -Actor 'Player' -Success $success `
        -ConsumesTurn $consumesTurn -Message $message -Before $before -After $after)
}
