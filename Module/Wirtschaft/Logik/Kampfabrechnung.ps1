#requires -Version 7.6
<#
Kampfabrechnung: Leistung als nachvollziehbare Zahlen und klare Grenzen.
Keine Boni für blindes Spammen: nur wirksame Fähigkeiten werden gezählt.
Die Gegnerstärke wird zu Kampfbeginn eingefroren, nicht nachträglich gewürfelt.
#>
function New-PerformanceRecord($Game, $Enemy, [bool]$IsBoss = $false) {
    $enemyLevel = [Math]::Max(1, [int]$Game.Level + $(if ($IsBoss) { 2 } elseif ($Game.Region -eq 'Ostschweiz') { 1 } else { 0 }))
    $playerHealth = [Math]::Max(1, [int]$Game.Player.HP)
    $enemyHealth = [Math]::Max(1, [int]$Enemy.HP)
    $enemyAttack = [Math]::Max(1, [int]((Get-Stats $Enemy).Attack))
    $playerAttack = [Math]::Max(1, [int]((Get-Stats $Game.Player).Attack))
    $strengthRatio = (($enemyHealth / [double]$playerHealth) + ($enemyAttack / [double]$playerAttack)) / 2.0
    return [pscustomobject]@{
        PlayerLevel = [int]$Game.Level
        EnemyLevel = $enemyLevel
        EnemyStrengthRatio = [Math]::Round($strengthRatio, 3)
        PlayerStartingHP = $playerHealth
        EnemyStartingHP = $enemyHealth
        PlayerDerailOccurred = $false
        PlayerEjections = 0
        EffectiveAbilityUses = 0
        StationOpportunities = 0
        StationActionsUsed = 0
        IsBoss = $IsBoss
    }
}

function Get-InspectionFine([int]$Ejected, [int]$CurrentMoney) {
    $uncapped = [Math]::Max(0, $Ejected) * [int]$script:EconomyRules.FinePerEjectedPassenger
    $maximumFine = [int][Math]::Floor([Math]::Max(0, $CurrentMoney) * [double]$script:EconomyRules.FineMaximumPercentOfMoney / 100.0)
    return [Math]::Min($uncapped, $maximumFine)
}

# Abrechnungsdaten werden vor der Anwendung berechnet; dadurch kann die Zusammenfassung dieselben Werte zeigen.
function Get-BattleSettlement($Game, [bool]$Victory) {
    [void](Initialize-EconomyState $Game)
    $performance = $Game.Battle.Performance
    $player = $Game.Player
    $enemy = $Game.Battle.Enemy
    $levelDifference = [int]$performance.EnemyLevel - [int]$performance.PlayerLevel
    # Levelbonus kann negativ sein. Er ist bewusst beidseitig begrenzt.
    $difficulty = [Math]::Max(-30, [Math]::Min(
        [int]$script:EconomyRules.MaxLevelBonusPercent,
        $levelDifference * [int]$script:EconomyRules.RewardLevelBonusPercent
    ))
    $strengthBonus = [Math]::Max(-10, [Math]::Min(20,
        [int][Math]::Round((([double]$performance.EnemyStrengthRatio - 1.0) * 25.0))
    ))
    $remainingHealth = [Math]::Max(0.0, [Math]::Min(1.0,
        [int]$player.HP / [double][Math]::Max(1, [int]$performance.PlayerStartingHP)
    ))
    $enemyRemaining = [Math]::Max(0.0, [Math]::Min(1.0,
        [int]$enemy.HP / [double][Math]::Max(1, [int]$performance.EnemyStartingHP)
    ))
    $healthBonus = [int][Math]::Round($remainingHealth * [int]$script:EconomyRules.MaxHealthBonusPercent)
    $abilityBonus = [Math]::Min([int]$script:EconomyRules.MaxAbilityBonusPercent,
        [Math]::Max(0, [int]$performance.EffectiveAbilityUses) * 5)
    $stationBonus = 0
    if ([int]$performance.StationOpportunities -gt 0) {
        $unused = [Math]::Max(0, [int]$performance.StationOpportunities - [int]$performance.StationActionsUsed)
        $stationBonus = [int][Math]::Round(
            [int]$script:EconomyRules.MaxStationBonusPercent * $unused / [double]$performance.StationOpportunities
        )
    }
    if ($Victory) {
        $multiplier = [Math]::Max(
            [int]$script:EconomyRules.MinimumRewardMultiplierPercent,
            [Math]::Min([int]$script:EconomyRules.MaximumRewardMultiplierPercent,
                100 + $difficulty + $strengthBonus + $healthBonus + $abilityBonus + $stationBonus
            )
        )
        $money = [Math]::Max(1, [int][Math]::Round([int]$script:EconomyRules.BaseVictoryCHF * $multiplier / 100.0))
        $experiencePoints = [Math]::Max(1, [int][Math]::Round([int]$script:EconomyRules.BaseVictoryXP * $multiplier / 100.0))
    }
    else {
        # Hoher Gegnerlevel und knappe Niederlage senken die Strafe.
        $closenessReduction = [int][Math]::Round((1.0 - $enemyRemaining) * 30)
        $penaltyPercent = [Math]::Max(35, [Math]::Min(160,
            100 - ($levelDifference * 10) - $closenessReduction
        ))
        $money = -[Math]::Min([int]$player.Money,
            [Math]::Max(1, [int][Math]::Round([int]$script:EconomyRules.BaseDefeatCHF * $penaltyPercent / 100.0)))
        $experiencePoints = 0
        $multiplier = $penaltyPercent
    }
    return [pscustomobject]@{
        Money = [int]$money
        XP = [int]$experiencePoints
        MultiplierPercent = [int]$multiplier
        LevelModifierPercent = [int]$difficulty
        StrengthModifierPercent = [int]$strengthBonus
        HealthModifierPercent = [int]$healthBonus
        AbilityModifierPercent = [int]$abilityBonus
        StationModifierPercent = [int]$stationBonus
    }
}

# Die Anwendung der Abrechnung bleibt von der Darstellung getrennt, um Seiteneffekte beim Anzeigen zu vermeiden.
function Apply-BattleSettlement($Game, $Settlement) {
    $Game.Player.Money = [Math]::Max(0, [int]$Game.Player.Money + [int]$Settlement.Money)
    $Game.XP = [int]$Game.XP + [int]$Settlement.XP
    $Game.Reputation = [Math]::Max(0, [Math]::Min(100,
        [int]$Game.Reputation + $(if ([int]$Settlement.Money -gt 0) { 2 } else { -3 })
    ))
}
