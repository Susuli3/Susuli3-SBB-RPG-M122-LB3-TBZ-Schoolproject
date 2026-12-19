#requires -Version 7.6
<#
Runden.ps1 - Rundenphasen
Aktualisiert Rundenressourcen und fuehrt den Gegnerzug aus.

Diese Implementierungsdatei wird von Ablauf.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Initialize-BattleTurn: Beginn eigener Runde: Restaurant produziert Essen; Cooldowns sinken.
function Initialize-BattleTurn {
    [CmdletBinding()]
    param ([Parameter(Mandatory)] [ValidateNotNull()] [pscustomobject] $Game)
    $player = $Game.Player
    if (Test-ActiveRestaurant $player) {
        $foodBefore = [int]$player.Food
        $player.Food = [Math]::Min(5, $foodBefore + 1)
        if ([int]$player.Food -gt $foodBefore) {
            Add-GameLog $Game (Get-GameText 'Runden.EssenProduziert')
        }
    }
    # Eine neue Runde aktualisiert nur den zufaelligen Schwarzfahreranteil;
    # permanente Tickets aus Klassenchaos bleiben bestehen. Im Save bleibt
    # das Ergebnis dieser Runde eingefroren (TurnStarted-Schutz).
    if ($Game.Battle.Turn -eq 13) { Add-GameLog $Game "Langkampf: Angriffsschaden steigt ab jetzt für beide Züge." }
    Shuffle-InvalidTickets $player
    if ($null -ne $Game.Battle -and $null -ne $Game.Battle.Enemy) {
        Shuffle-InvalidTickets $Game.Battle.Enemy
    }
    if ($player.VIPAbilityCooldown -gt 0) { $player.VIPAbilityCooldown-- }
    if ($player.ChaosAbilityCooldown -gt 0) { $player.ChaosAbilityCooldown-- }
    if ($player.InspectorCooldown -gt 0) { $player.InspectorCooldown-- }
    if ([int]$player.HealingCooldown -gt 0) { $player.HealingCooldown-- }
    if ($player.FineTurns -gt 0) { $player.FineTurns-- }
}


# Get-EnemyAttackPercentage: Stufenskalierung nur fuer normale Gegnerangriffe.
# Das Ergebnis wird sowohl im Kampf als auch bei der Anzeige benutzt.
# Die Wagenformation und ihre Grundwerte bleiben unveraendert.
function Get-EnemyAttackPercentage([int]$PlayerLevel) {
    $level = [Math]::Max(1, $PlayerLevel)
    return [int][Math]::Min(100, 55 + (10 * ($level - 1)))
}


# Invoke-EnemyTurn: Einfache Gegner-KI wählt zwischen Kontrolle, Wagenfähigkeiten, Essen und Angriff.
function Get-RegionalEnemyAttackPercentage($Game) {
    # Regionale Obergrenzen: Ein hoher Spielerlevel macht alte Strecken
    # nicht immer schwieriger. Der Bosszuschlag bleibt separat.
    $value = switch ($Game.Region) {
        'Alpenraum' { [Math]::Min(72, 62 + 3 * [Math]::Max(0, $Game.Level - 3)) }
        'Ostschweiz' { [Math]::Min(85, 73 + 2 * [Math]::Max(0, $Game.Level - 6)) }
        default { [Math]::Min(65, (Get-EnemyAttackPercentage ([int]$Game.Level))) }
    }
    if ($null -ne $Game.Battle -and $null -ne $Game.Battle.Performance -and
        $Game.Battle.Performance.IsBoss) { $value += 10 }
    return [Math]::Min(100, $value)
}

function Invoke-EnemyTurn {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [ValidateNotNull()] [pscustomobject] $Game,
        [ValidateRange(1, 100)] [int] $DecisionRoll,
        [switch] $Quiet,
        [switch] $PassThru
    )
    $enemy = $Game.Battle.Enemy
    $player = $Game.Player
    if ($enemy.HP -le 0 -or $player.HP -le 0) { return }
    if ($enemy.VIPAbilityCooldown -gt 0) { $enemy.VIPAbilityCooldown-- }
    if ($enemy.ChaosAbilityCooldown -gt 0) { $enemy.ChaosAbilityCooldown-- }
    if ($enemy.InspectorCooldown -gt 0) { $enemy.InspectorCooldown-- }
    if ($enemy.FineTurns -gt 0) { $enemy.FineTurns-- }
    if (Test-ActiveRestaurant $enemy) { $enemy.Food = [Math]::Min(5, [int]$enemy.Food + 1) }
    # 70% Grundwahrscheinlichkeit für einen Angriff; Spezialzüge seltener.
    if (-not $PSBoundParameters.ContainsKey('DecisionRoll')) {
        $DecisionRoll = Get-GameRandomNumber 1 100
    }
    $action = Select-EnemyAction $Game $DecisionRoll
    $message = ''
    switch ($action) {
        'Inspect' { $message = Invoke-TicketInspection $enemy $player $Game }
        'VIP' {
            $result = Invoke-WagonAbility $enemy $player 'V'
            if ($result.Success) { $message = $result.Message }
            else {
                $action = 'Attack'
                $message = Invoke-TrainAttack $enemy $player $Game.Route.Stages[$Game.StageIndex] (Get-RegionalEnemyAttackPercentage $Game) -BattleRound $Game.Battle.Turn
            }
        }
        'Chaos' {
            $result = Invoke-WagonAbility $enemy $player 'S'
            if ($result.Success) { $message = $result.Message }
            else {
                $action = 'Attack'
                $message = Invoke-TrainAttack $enemy $player $Game.Route.Stages[$Game.StageIndex] (Get-RegionalEnemyAttackPercentage $Game) -BattleRound $Game.Battle.Turn
            }
        }
        'Heal' {
            $enemy.Food--
            [void](Add-WagonHealing $enemy 15)
            $message = (Get-GameText 'Runden.Restaurant15Hp')
        }
        default {
            # Spielerstufe 1: 55% gegnerische Angriffskraft.
            # Pro weiterer Stufe kommen 10 Prozentpunkte hinzu, maximal 100%.
            # So bleiben echte und simulierte Wagenformationen erhalten,
            # aber Einsteiger werden nicht sofort von hohen Werten getroffen.
            # Die Stufe ist waehrend eines Kampfes konstant; sie erhoeht sich
            # nur beim erfolgreichen Abschluss eines Kampfes.
            $attackPercentage = Get-RegionalEnemyAttackPercentage $Game

            $message = Invoke-TrainAttack $enemy $player `
                $Game.Route.Stages[$Game.StageIndex] $attackPercentage -BattleRound $Game.Battle.Turn
        }
    }
    if (@($player.Wagons | Where-Object { $_.Derailed }).Count -gt 0) {
        $Game.Battle.Performance.PlayerDerailOccurred = $true
    }
    # Separater Verlauf für Gegnerzüge; wird im Save mitgespeichert.
    $logEintrag = (Get-GameText 'Runden.GegnerPraefix') + $message
    Add-EnemyLog $Game $logEintrag
    if (-not $Quiet) { Write-GameMessage $logEintrag }
    if ($PassThru) {
        return [pscustomobject]@{ Action = $action; Message = $logEintrag }
    }
}
