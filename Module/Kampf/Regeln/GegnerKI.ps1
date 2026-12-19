#requires -Version 7.6
<#
GegnerKI.ps1 - Gegnerentscheidung
Waehlt die Gegneraktion anhand eines Zufallswurfs und der Ressourcen.

Diese Implementierungsdatei wird von Regeln.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Select-EnemyAction: Testbare KI-Entscheidung anhand eines Würfels (1..100).
# 1..12: Kontrolle, 13..24: Entgleisung, 25..30: Essen, 31..100: Angriff.
# Falls eine Spezialaktion nicht möglich ist, wird direkt angegriffen.
# So greift der Gegner mindestens in 70% seiner eigenen Züge an.
function Select-EnemyAction($Game, [int]$Roll) {
    $enemy = $Game.Battle.Enemy
    $player = $Game.Player
    $active = @($player.Wagons | Where-Object { -not $_.Derailed })
    if ($Roll -le 12 -and $enemy.Inspector -and -not (Can-Inspect $Game $enemy)) {
        return 'Inspect'
    }
    if ($Roll -ge 13 -and $Roll -le 17 -and $enemy.VIPAbilityCooldown -eq 0 -and
        @($enemy.Wagons | Where-Object { $_.Kind -eq 'First' -and -not $_.Derailed -and $_.Passengers -ge 4 }).Count -gt 0 -and
        @($enemy.Wagons | Where-Object { $_.Kind -eq 'Second' -and -not $_.Derailed -and $_.Passengers -lt $_.Capacity }).Count -gt 0) {
        return 'VIP'
    }
    if ($Roll -ge 18 -and $Roll -le 21 -and $enemy.ChaosAbilityCooldown -eq 0 -and
        @($enemy.Wagons | Where-Object { $_.Kind -eq 'Second' -and -not $_.Derailed -and $_.Passengers -ge 6 }).Count -gt 0 -and
        @($player.Wagons | Where-Object { $_.Kind -eq 'First' -and -not $_.Derailed }).Count -gt 0) {
        return 'Chaos'
    }
    if ($Roll -ge 22 -and $Roll -le 24 -and $enemy.Energy -ge 2 -and $active.Count -gt 1) {
        return 'Derail'
    }
    if ($Roll -ge 25 -and $Roll -le 30 -and $enemy.Food -gt 0 -and $enemy.HP -lt ((Get-Stats $enemy).MaxHP - 12)) {
        return 'Heal'
    }
    return 'Attack'
}
