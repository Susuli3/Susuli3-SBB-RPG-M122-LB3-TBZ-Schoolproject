#requires -Version 7.6
# Simuliert mit den echten Regel- und Ablaufmodulen, ohne Konsoleneingabe.
# Die Tests laufen in separaten Prozessen. Nur dort wird die Speicherung
# durch eine leere Funktion ersetzt, um I/O aus den Messungen herauszuhalten.
function Invoke-BalanceCase($Spec, $GameState = $null) {
    $null = Get-Random -SetSeed ([int]$Spec.Seed)
    $stops = @((New-JourneyStop 'Zürich HB' '' '' 0))
    foreach ($name in @('Olten','Bern','Lausanne','Genève')) { $stops += New-JourneyStop $name '' '' 1 }
    $route = New-JourneyRoute 'BALANCE' $Spec.Enemy $stops $Spec.Delay $Spec.Occupancy $Spec.Construction
    if ($null -eq $GameState) {
        $game = New-Game $route
        $game.Level=$Spec.Level
        $game.Region=$Spec.Region
        $game.Player.Category=$Spec.Category
        $game.Player.Wagons = @(foreach ($code in $Spec.Wagons.ToCharArray()) {
            switch -CaseSensitive ($code) {
                'S' { New-Wagon 'Second' }
                'F' { New-Wagon 'First' }
                'R' { New-Wagon 'Restaurant' }
                's' { New-Wagon 'Second' 2 }
                'f' { New-Wagon 'First' 2 }
            }
        })
        [void](Sync-TrainHealth $game.Player)
        $game.Player.TraktionLevel=$Spec.Traction
        $game.StationUnlocked=$Spec.Station
        $game.Player.InspectorUpgrade=$Spec.Compliance
    } else {
        $game = $GameState
        $stops = @($game.Route.JourneyStops)
    }
    $game.NextBattleBoss=$Spec.Boss
    $game.InRun=$true
    Start-Battle $game
    $actions = @{}
    $denied=0
    $firstHalt=0
    while ($game.Battle.Phase -ne 'Completed' -and $game.Battle.Turn -le 40) {
        Initialize-BattleRound $game
        $p=$game.Player
        $e=$game.Battle.Enemy
        $turn=$game.Battle.Turn
        $max=(Get-Stats $p).MaxHP
        $hurt=$max-$p.HP
        $repair=-1
        for($i=0;$i -lt $p.Wagons.Count;$i++){if($p.Wagons[$i].Derailed){$repair=$i;break}}
        $choices = @(
            if($turn -le @($Spec.Opening).Count){$Spec.Opening[$turn-1]}
            if($Spec.Policy -eq 'Random') { @('Attack','Attack','Defend','Eat','Inspect','Chaos','VIP','StationRepair','StationPassengers') | Get-Random }
            if($Spec.Policy -eq 'Defend' -and $turn%2 -eq 1){'Defend'}
            if($Spec.Policy -eq 'Heal' -and $hurt -ge 20){'Eat'}
            if($Spec.Policy -eq 'Inspect' -and $turn%3 -eq 1){'Inspect'}
            if($Spec.Policy -eq 'VIP' -and $turn%3 -eq 1){'VIP'}
            if($Spec.Policy -eq 'Chaos' -and $turn%3 -eq 1){'Chaos'}
            if($Spec.Policy -in @('Adaptive','Station')){
                $atk=(Get-Stats $p).Attack
                if($e.HP -le [Math]::Max(2,0.65*$atk)){'Attack'}
                if($repair -ge 0 -and $e.HP -gt 2*$atk){'StationRepair'}
                if($p.HP -lt 0.55*$max -and $hurt -ge 20 -and $turn%2 -eq 0){'Eat'}
                if($Spec.Policy -eq 'Station' -or $p.HP -lt 0.75*$max){'StationPassengers'}
                if($turn%4 -eq 1 -and $e.HP -gt 3*$atk){'Chaos';'Inspect';'VIP'}
                if($p.HP -lt 0.5*$max -and -not $p.PreparedAttack){'Defend'}
            }
            'Attack'
        )
        foreach($action in $choices){
            $result=Submit-BattlePlayerAction -GameState $game -Action $action -WagonIndex $repair
            if($result.ConsumesTurn){
                $actions[$action]=1+[int]$actions[$action]
                break
            }
            $denied++
        }
        if($game.Battle.Phase -eq 'Completed'){break}
        [void](Invoke-PendingEnemyTurn $game)
        if($game.Battle.Phase -eq 'Completed'){break}
        [void](Complete-BattleRound $game)
        if($firstHalt -eq 0 -and $game.Battle.Journey.CurrentStopIndex -gt 0){$firstHalt=$turn}
    }
    $rounds=$game.Battle.Turn
    $won=$game.Battle.Enemy.HP -le 0
    $lost=$game.Player.HP -le 0
    $arrived=$game.Battle.Journey.CurrentStopIndex -ge $stops.Count-1
    $remaining=$game.Player.HP
    $settlement=Get-BattleSettlement $game $won
    [pscustomobject]@{ Group=$Spec.Group; Build=$Spec.Wagons; Class=$Spec.Category; Level=$Spec.Level; Region=$Spec.Region; Enemy=$Spec.Enemy; Boss=$Spec.Boss; Policy=$Spec.Policy; Opening=($Spec.Opening -join '+'); Seed=$Spec.Seed; Win=[int]$won; Loss=[int]$lost; Timeout=[int](-not ($won -or $lost)); Rounds=$rounds; CHF=$settlement.Money; FirstHalt=$firstHalt; LastHalt=[int]$arrived; HP=$remaining; Denied=$denied; Attack=[int]$actions.Attack; Defend=[int]$actions.Defend; Eat=[int]$actions.Eat; Inspect=[int]$actions.Inspect; Chaos=[int]$actions.Chaos; VIP=[int]$actions.VIP; StationRepair=[int]$actions.StationRepair; StationPassengers=[int]$actions.StationPassengers }
}

function Disable-SimulationSaves {
    # Ausschliesslich in diesem separaten Testprozess. Die echten Save-Tests
    # verwenden weiterhin das unveränderte Speicher-Modul.
    foreach($moduleName in 'Regeln','Ablauf') {
        & (Get-Module $moduleName) { function script:Save-Game { param($Game) } }
    }
}

function Run-BalanceWorker([string]$CasesPath,[string]$OutputPath) {
    Disable-SimulationSaves
    $cases = Get-Content -LiteralPath $CasesPath -Raw | ConvertFrom-Json
    @(foreach($case in $cases){ Invoke-BalanceCase $case }) | Export-Csv -LiteralPath $OutputPath -NoTypeInformation
}
