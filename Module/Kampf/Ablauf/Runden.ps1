#requires -Version 5.1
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
            Add-GameLog $Game 'Restaurantwagen produziert +1 Essen.'
        }
    }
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
function Enemy-Turn($Game) {
    $enemy = $Game.Battle.Enemy
    $player = $Game.Player
    if ($enemy.HP -le 0 -or $player.HP -le 0) { return }
    if ($enemy.InspectorCooldown -gt 0) { $enemy.InspectorCooldown-- }
    if ($enemy.FineTurns -gt 0) { $enemy.FineTurns-- }
    if (Has-Restaurant $enemy) { $enemy.Food = [Math]::Min(5, [int]$enemy.Food + 1) }
    # 70% Grundwahrscheinlichkeit für einen Angriff; Spezialzüge seltener.
    $action = Select-EnemyAction $Game (Random-Number 1 100)
    $message = ''
    switch ($action) {
        'Inspect' { $message = Inspector-Check $enemy $player }
        'Derail' {
            $candidates = @()
            for ($i=0; $i -lt @($player.Wagons).Count; $i++) {
                if (-not $player.Wagons[$i].Derailed) {
                    $candidates += $i
                }
            }
            $target = $candidates | Get-Random
            $message = Action-Derail $enemy $player $target
        }
        'Heal' {
            $enemy.Food--
            [void](Add-WagonHealing $enemy 15)
            $message = 'Restaurant: +15 HP.'
        }
        default {
            # Spielerstufe 1: 55% gegnerische Angriffskraft.
            # Pro weiterer Stufe kommen 10 Prozentpunkte hinzu, maximal 100%.
            # So bleiben echte und simulierte Wagenformationen erhalten,
            # aber Einsteiger werden nicht sofort von hohen Werten getroffen.
            # Die Stufe ist waehrend eines Kampfes konstant; sie erhoeht sich
            # nur beim erfolgreichen Abschluss eines Kampfes.
            $attackPercentage = Get-EnemyAttackPercentage ([int]$Game.Level)

            $message = Action-Attack $enemy $player `
                $Game.Route.Stages[$Game.StageIndex] $attackPercentage
        }
    }
    # Separater Verlauf für Gegnerzüge; wird im Save mitgespeichert.
    $logEintrag = '[Gegner] ' + $message
    Say $logEintrag
    Add-EnemyLog $Game $logEintrag
}
