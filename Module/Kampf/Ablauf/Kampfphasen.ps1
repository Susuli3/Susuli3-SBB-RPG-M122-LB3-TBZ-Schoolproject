#requires -Version 7.6
# Jede Phase wird zusammen mit ihren Spielwerten atomar gespeichert.
# Bei einem Abbruch wird ausschliesslich die nächste offene Phase ausgeführt.

function Assert-BattlePhase {
    param ($GameState, [string] $ExpectedPhase)
    if ($null -eq $GameState.Battle -or $GameState.Battle.Phase -ne $ExpectedPhase) {
        throw "Kampfphase stimmt nicht: Erwartet $ExpectedPhase."
    }
}

function Test-BattleFinished {
    param ($GameState)
    return ($GameState.Player.HP -le 0 -or $GameState.Battle.Enemy.HP -le 0)
}

function Initialize-BattleRound {
    [CmdletBinding()]
    param ([Parameter(Mandatory)] [ValidateNotNull()] [pscustomobject] $GameState)

    Assert-BattlePhase $GameState 'RoundStart'
    if (Test-BattleFinished $GameState) { throw 'Der Kampf ist bereits beendet.' }
    if ($GameState.Battle.TurnStarted -ne $GameState.Battle.Turn) {
        Initialize-BattleTurn $GameState
        $GameState.Battle.TurnStarted = $GameState.Battle.Turn
    }
    $GameState.Battle.Phase = 'AwaitingPlayer'
    Save-Game $GameState
}

function Submit-BattlePlayerAction {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [ValidateNotNull()] [pscustomobject] $GameState,
        [Parameter(Mandatory)] [ValidateSet('Attack', 'Defend', 'Eat', 'Inspect', 'Chaos', 'VIP', 'StationPassengers', 'StationRepair')] [string] $Action,
        [int] $WagonIndex = -1
    )

    Assert-BattlePhase $GameState 'AwaitingPlayer'
    if (Test-BattleFinished $GameState) { throw 'Der Kampf ist bereits beendet.' }
    $result = Invoke-PlayerBattleAction -GameState $GameState -Action $Action -WagonIndex $WagonIndex
    if ($result.ConsumesTurn) {
        Add-GameLog $GameState $result.Message
        if ($result.After.PlayerDerailments -gt 0) {
            $GameState.Battle.Performance.PlayerDerailOccurred = $true
        }
        $GameState.Battle.Phase = if (Test-BattleFinished $GameState) { 'Completed' } else { 'EnemyPending' }
        Save-Game $GameState
    }
    return $result
}

function Invoke-PendingEnemyTurn {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [ValidateNotNull()] [pscustomobject] $GameState,
        [ValidateRange(1, 100)] [int] $DecisionRoll
    )

    Assert-BattlePhase $GameState 'EnemyPending'
    if (Test-BattleFinished $GameState) { throw 'Der Kampf ist bereits beendet.' }
    $before = Get-BattleVisualSnapshot $GameState
    $enemyParameters = @{ Game = $GameState; PassThru = $true; Quiet = $true }
    if ($PSBoundParameters.ContainsKey('DecisionRoll')) { $enemyParameters.DecisionRoll = $DecisionRoll }
    $enemyResult = Invoke-EnemyTurn @enemyParameters
    $after = Get-BattleVisualSnapshot $GameState
    $result = New-BattleActionResult -Action $enemyResult.Action -Actor 'Enemy' -Success $true `
        -ConsumesTurn $true -Message $enemyResult.Message -Before $before -After $after
    $GameState.Battle.Phase = if (Test-BattleFinished $GameState) { 'Completed' } else { 'RoundEnd' }
    Save-Game $GameState
    return $result
}

function Complete-BattleRound {
    [CmdletBinding()]
    param ([Parameter(Mandatory)] [ValidateNotNull()] [pscustomobject] $GameState)

    Assert-BattlePhase $GameState 'RoundEnd'
    if (Test-BattleFinished $GameState) { throw 'Der Kampf ist bereits beendet.' }
    $arrivalMessage = Update-JourneyTurn $GameState
    if ($arrivalMessage) { Add-GameLog $GameState $arrivalMessage }
    $GameState.Battle.Turn++
    $GameState.Battle.Phase = 'RoundStart'
    Save-Game $GameState
    return $arrivalMessage
}
