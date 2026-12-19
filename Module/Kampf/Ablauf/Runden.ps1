#requires -Version 7.6
<#
Runden.ps1 - Rundenphasen
Aktualisiert Rundenressourcen und fuehrt den Gegnerzug aus.

Diese Implementierungsdatei wird von Ablauf.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Turn-Start: Beginn eigener Runde: Restaurant produziert Essen; Cooldowns sinken.
function Turn-Start($Game) {
    $player = $Game.Player
    if (Has-Restaurant $player) {
        $foodBefore = [int]$player.Food
        $player.Food = [Math]::Min(5, $foodBefore + 1)
        if ([int]$player.Food -gt $foodBefore) {
            Add-GameLog $Game (Get-GameText 'Runden.EssenProduziert')
        }
    }
    # Eine neue Runde aktualisiert nur den zufaelligen Schwarzfahreranteil;
    # permanente Tickets aus Klassenchaos bleiben bestehen. Im Save bleibt
    # das Ergebnis dieser Runde eingefroren (TurnStarted-Schutz).
    Shuffle-InvalidTickets $player
    if ($null -ne $Game.Battle -and $null -ne $Game.Battle.Enemy) {
        Shuffle-InvalidTickets $Game.Battle.Enemy
    }
    if ($player.VIPAbilityCooldown -gt 0) { $player.VIPAbilityCooldown-- }
    if ($player.ChaosAbilityCooldown -gt 0) { $player.ChaosAbilityCooldown-- }
    if ($player.InspectorCooldown -gt 0) { $player.InspectorCooldown-- }
    if ($player.FineTurns -gt 0) { $player.FineTurns-- }
}


# Get-EnemyAttackPercentage: Stufenskalierung nur fuer normale Gegnerangriffe.
# Das Ergebnis wird sowohl im Kampf als auch bei der Anzeige benutzt.
# Die Wagenformation und ihre Grundwerte bleiben unveraendert.
function Get-EnemyAttackPercentage([int]$PlayerLevel) {
    $level = [Math]::Max(1, $PlayerLevel)
    return [int][Math]::Min(100, 55 + (10 * ($level - 1)))
}


# Enemy-Turn: Einfache Gegner-KI wählt zwischen Kontrolle, Entgleisung, Essen und Angriff.
function Get-RegionalEnemyAttackPercentage($Game) {
    $value = Get-EnemyAttackPercentage ([int]$Game.Level)
    if ($Game.Region -eq 'Alpenraum') { $value += 10 }
    if ($Game.Region -eq 'Ostschweiz') { $value += 20 }
    if ($null -ne $Game.Battle -and $null -ne $Game.Battle.Performance -and
        $Game.Battle.Performance.IsBoss) { $value += 10 }
    return [Math]::Min(100, $value)
}

function Enemy-Turn($Game) {
    $enemy = $Game.Battle.Enemy
    $player = $Game.Player
    if ($enemy.HP -le 0 -or $player.HP -le 0) { return }
    if ($enemy.VIPAbilityCooldown -gt 0) { $enemy.VIPAbilityCooldown-- }
    if ($enemy.ChaosAbilityCooldown -gt 0) { $enemy.ChaosAbilityCooldown-- }
    if ($enemy.InspectorCooldown -gt 0) { $enemy.InspectorCooldown-- }
    if ($enemy.FineTurns -gt 0) { $enemy.FineTurns-- }
    if (Has-Restaurant $enemy) { $enemy.Food = [Math]::Min(5, [int]$enemy.Food + 1) }
    # 70% Grundwahrscheinlichkeit für einen Angriff; Spezialzüge seltener.
    $action = Select-EnemyAction $Game (Random-Number 1 100)
    $message = ''
    switch ($action) {
        'Inspect' { $message = Inspector-Check $enemy $player $Game }
        'Derail' {
            $candidates = @()
            for ($wagonIndex=0; $wagonIndex -lt @($player.Wagons).Count; $wagonIndex++) {
                if (-not $player.Wagons[$wagonIndex].Derailed) {
                    $candidates += $wagonIndex
                }
            }
            $target = $candidates | Get-Random
            $message = Action-Derail $enemy $player $target
        }
        'VIP' {
            $result = Invoke-WagonAbility $enemy $player 'V'
            if ($result.Success) { $message = $result.Message }
            else {
                $message = Action-Attack $enemy $player $Game.Route.Stages[$Game.StageIndex] (Get-RegionalEnemyAttackPercentage $Game)
            }
        }
        'Chaos' {
            $result = Invoke-WagonAbility $enemy $player 'S'
            if ($result.Success) { $message = $result.Message }
            else {
                $message = Action-Attack $enemy $player $Game.Route.Stages[$Game.StageIndex] (Get-RegionalEnemyAttackPercentage $Game)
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

            $message = Action-Attack $enemy $player `
                $Game.Route.Stages[$Game.StageIndex] $attackPercentage
        }
    }
    if (@($player.Wagons | Where-Object { $_.Derailed }).Count -gt 0) {
        $Game.Battle.Performance.PlayerDerailOccurred = $true
    }
    # Separater Verlauf für Gegnerzüge; wird im Save mitgespeichert.
    $logEintrag = (Get-GameText 'Runden.GegnerPraefix') + $message
    Say $logEintrag
    Add-EnemyLog $Game $logEintrag
}
