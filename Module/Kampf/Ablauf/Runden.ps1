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
        $player.Food = [Math]::Min(5, [int]$player.Food + 1)
        Say 'Restaurantwagen produziert +1 Essen.'
    }
    if ($player.InspectorCooldown -gt 0) { $player.InspectorCooldown-- }
    if ($player.FineTurns -gt 0) { $player.FineTurns-- }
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
            $enemy.HP = Limit ([int]$enemy.HP + 15) 0 (Get-Stats $enemy).MaxHP
            $message = 'Restaurant: +15 HP.'
        }
        default {
            $message = Action-Attack $enemy $player $Game.Route.Stages[$Game.StageIndex]
        }
    }
    # Separater Verlauf für Gegnerzüge; wird im Save mitgespeichert.
    $logEintrag = '[Gegner] ' + $message
    Say $logEintrag
    Add-EnemyLog $Game $logEintrag
}
