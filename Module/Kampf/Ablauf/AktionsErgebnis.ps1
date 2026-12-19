#requires -Version 7.6
# Aktionsresultate sind normale PowerShell-Objekte. Sie werden nicht gespeichert:
# der Spielstand enthält die bereits angewendeten Regeln und die nächste Phase.

# Momentaufnahmen enthalten bewusst nur die für die Rückmeldung benötigten Werte, keine Kopie des Spielstands.
function Get-BattleVisualSnapshot {
    param ([Parameter(Mandatory)] [ValidateNotNull()] [pscustomobject] $GameState)

    return [pscustomobject]@{
        PlayerHealth = [int]$GameState.Player.HP
        EnemyHealth = [int]$GameState.Battle.Enemy.HP
        PlayerDerailments = @($GameState.Player.Wagons | Where-Object { $_.Derailed }).Count
        EnemyDerailments = @($GameState.Battle.Enemy.Wagons | Where-Object { $_.Derailed }).Count
    }
}

# Ereignisse werden aus Vorher/Nachher abgeleitet. Die Anzeige muss weder Angriff noch Schaden erraten.
function New-BattleActionResult {
    param (
        [string] $Action,
        [string] $Actor,
        [bool] $Success,
        [bool] $ConsumesTurn,
        [string] $Message,
        [pscustomobject] $Before,
        [pscustomobject] $After
    )

    $events = @()
    if ($After.PlayerHealth -ne $Before.PlayerHealth) { $events += 'PlayerHealthChanged' }
    if ($After.EnemyHealth -ne $Before.EnemyHealth) { $events += 'EnemyHealthChanged' }
    if ($After.PlayerDerailments -gt $Before.PlayerDerailments) { $events += 'PlayerDerailment' }
    if ($After.EnemyDerailments -gt $Before.EnemyDerailments) { $events += 'EnemyDerailment' }

    return [pscustomobject]@{
        Action = $Action
        Actor = $Actor
        Success = $Success
        ConsumesTurn = $ConsumesTurn
        Message = $Message
        Before = $Before
        After = $After
        Events = $events
    }
}

# Die Ansicht reagiert auf das Ergebnis, nie auf einen geratenen Tastendruck.
function Show-BattleActionResult {
    param ($GameState, $Result)

    if ($Result.Actor -eq 'Enemy') {
        Show-Subsection (Get-GameText 'Kampfmenue.Gegnerzug')
    }
    Write-GameMessage $Result.Message
    if (-not $Result.ConsumesTurn) { return }

    if ($Result.Actor -eq 'Enemy') {
        Show-TrainActionAnimation $GameState.Battle.Enemy -Enemy -Action $Result.Action
    } else {
        Show-TrainActionAnimation $GameState.Player -Action $Result.Action
    }
    if ('PlayerDerailment' -in $Result.Events) {
        Show-TrainActionAnimation $GameState.Player -Derailment
    }
    if ('EnemyDerailment' -in $Result.Events) {
        Show-TrainActionAnimation $GameState.Battle.Enemy -Enemy -Derailment
    }
    if ('PlayerHealthChanged' -in $Result.Events) {
        Show-HealthTransition (Get-GameText 'Konsole.DeinHp') $Result.Before.PlayerHealth `
            $Result.After.PlayerHealth ([int](Get-Stats $GameState.Player).MaxHP)
    }
    if ('EnemyHealthChanged' -in $Result.Events) {
        Show-HealthTransition (Get-GameText 'Konsole.GegnerHp') $Result.Before.EnemyHealth `
            $Result.After.EnemyHealth ([int](Get-Stats $GameState.Battle.Enemy).MaxHP)
    }
}
