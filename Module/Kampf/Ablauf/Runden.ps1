#requires -Version 5.1
<#
Runden.ps1 - Ablauf und Eingabe im Kampf: wer wann handelt und was angezeigt wird.
Diese Datei wird nur von Ablauf.psm1 geladen. Nicht direkt starten.
#>

# Turn-Start: Beginn eigener Runde: Restaurant produziert Essen; Cooldowns sinken.
function Turn-Start($Game) {
    $p = $Game.Player
    if (Has-Restaurant $p) {
        $p.Food = [Math]::Min(5, [int]$p.Food + 1)
        Say 'Restaurantwagen produziert +1 Essen.'
    }
    if ($p.InspectorCooldown -gt 0) { $p.InspectorCooldown-- }
    if ($p.FineTurns -gt 0) { $p.FineTurns-- }
}


# Enemy-Turn: Einfache Gegner-KI wählt zwischen Kontrolle, Entgleisung, Essen und Angriff.
function Enemy-Turn($Game) {
    $e = $Game.Battle.Enemy
    $p = $Game.Player
    if ($e.HP -le 0 -or $p.HP -le 0) { return }
    if ($e.InspectorCooldown -gt 0) { $e.InspectorCooldown-- }
    if ($e.FineTurns -gt 0) { $e.FineTurns-- }
    if (Has-Restaurant $e) { $e.Food = [Math]::Min(5, [int]$e.Food + 1) }
    # 70% Grundwahrscheinlichkeit für einen Angriff; Spezialzüge seltener.
    $aktion = Select-EnemyAction $Game (Random-Number 1 100)
    $meldung = ''
    switch ($aktion) {
        'Inspect' { $meldung = Inspector-Check $e $p }
        'Derail' {
            $candidates = @()
            for ($i=0; $i -lt @($p.Wagons).Count; $i++) { if (-not $p.Wagons[$i].Derailed) { $candidates += $i } }
            $target = $candidates | Get-Random
            $meldung = Action-Derail $e $p $target
        }
        'Heal' {
            $e.Food--
            $e.HP = Limit ([int]$e.HP + 15) 0 (Get-Stats $e).MaxHP
            $meldung = 'Restaurant: +15 HP.'
        }
        default { $meldung = Action-Attack $e $p $Game.Route.Stages[$Game.StageIndex] }
    }
    # Separater Verlauf für Gegnerzüge; wird im Save mitgespeichert.
    $logEintrag = '[Gegner] ' + $meldung
    Say $logEintrag
    Add-EnemyLog $Game $logEintrag
}

