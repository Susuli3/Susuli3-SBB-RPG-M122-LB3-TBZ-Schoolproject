#requires -Version 7.6
# Durchgehende Laufbahn: keine Geschenke, keine manipulierten Fortschrittswerte.
# Alle Käufe und Abrechnungen verwenden die Spielregeln.
function Invoke-CareerSimulation([int]$Seed, [int]$MaximumBattles = 105) {
    $network = Get-WorldMapNetwork
    $game = New-Game (New-WorldMapJourney $network 'ZH' 'OL' @('Mittelland'))
    $current = 'ZH'
    $milestones = @{}
    $firstPurchase = 0
    for ($battleNumber=1; $battleNumber -le $MaximumBattles; $battleNumber++) {
        if ($game.Player.Category -eq 'IC') { break }
        [void](Repair-TrainAtDepot $game)
        if ((Get-EvolutionProgress $game).Ready) {
            $purchase = Invoke-ShopPurchase $game '7'
            if ($purchase.Success) { $milestones[$game.Player.Category] = $battleNumber-1 }
        }
        if ($game.Player.Category -eq 'IC') { break }
        $targetCount = switch ($game.Player.Category) { 'S' {4}; 'RE' {5}; 'IR' {7}; default {9} }
        if ($game.Player.Wagons.Count -lt $targetCount) {
            $product = if (@($game.Player.Wagons | Where-Object Kind -eq 'First').Count -lt [Math]::Ceiling($targetCount/2.0)) { '2' } else { '1' }
            $purchase = Invoke-ShopPurchase $game $product
            if ($purchase.Success) {
                [void](Equip-OwnedWagon $game.Player ($game.Player.OwnedWagons.Count-1))
                if (-not $firstPurchase) { $firstPurchase = $battleNumber-1 }
            }
        }
        elseif ($game.Player.Category -ne 'S' -and @($game.Player.Wagons | Where-Object {$_.Kind -eq 'First' -and $_.Decks -eq 2}).Count -lt $(if ($game.Player.Category -eq 'RE') { 1 } else { 2 })) {
            for($i=0;$i -lt $game.Player.Wagons.Count;$i++) {
                if($game.Player.Wagons[$i].Kind -eq 'First' -and $game.Player.Wagons[$i].Decks -eq 1) {
                    [void](Invoke-ShopPurchase $game '4' -WagonIndex $i); break
                }
            }
        }
        elseif ($game.Player.TraktionLevel -lt $(if ($game.Player.Category -eq 'S') { 1 } else { 2 })) { [void](Invoke-ShopPurchase $game '8') }
        elseif (-not $game.StationUnlocked) { [void](Invoke-ShopPurchase $game '6') }

        [void](Repair-TrainAtDepot $game)
        $open = @(Get-RegionCatalog | Where-Object { Test-RegionAccess $game $_.Id } | ForEach-Object Id)
        $game.UnlockedRegions = @($game.UnlockedRegions + $open | Sort-Object -Unique)
        $plans = Get-WorldMapPlans $network $current $open
        $desiredRegion = switch ($game.Player.Category) { 'S' {'Mittelland'}; 'RE' {'Alpenraum'}; default {'Ostschweiz'} }
        $deckReady = $game.Player.Category -eq 'S' -or @($game.Player.Wagons | Where-Object {$_.Kind -eq 'First' -and $_.Decks -eq 2}).Count -ge 1
        $canChallenge = $deckReady -and $game.Level -ge 2 -and $game.Wins -ge 3 -and $desiredRegion -notin @($game.Economy.DefeatedBossRegions) -and $game.Player.Wagons.Count -ge $targetCount
        $sortRules = @(
            @{Expression={ [int]($network.Stations[$_].Region -ne $desiredRegion) }}
            @{Expression={ [int]($network.Stations[$_].Name -in @($game.VisitedStations)) }}
            @{Expression={ [int]$game.CompletedRoutes.PSObject.Properties[(@($network.Stations[$current].Name,$network.Stations[$_].Name) | Sort-Object) -join ' ↔ '].Value }}
            @{Expression={ [string]$_ }}
        )
        $targets = @($plans.Keys | Sort-Object -Property $sortRules)
        if (-not $targets.Count) { throw 'Karriere ohne erreichbares Ziel.' }
        # Nach einer Niederlage auf eine sichere Mittelland-Fahrt ausweichen.
        if ($game.ReturnToDepot -or ($game.Player.Category -ne 'S' -and -not $deckReady)) {
            $safe = @($targets | Where-Object { $network.Stations[$_].Region -eq 'Mittelland' })
            if ($safe.Count) { $targets = $safe }
        }
        $target = $targets[0]
        $game.Route = New-WorldMapJourney $network $current $target $open
        $game.RouteCompleted=$false
        $game.Region=$network.Stations[$target].Region
        $game.StageIndex=0
        $spec = [pscustomobject]@{
            Seed=$Seed*1000+$battleNumber; Boss=($canChallenge -and $game.Region -eq $desiredRegion)
            Policy='Adaptive'; Opening=@(); Wagons=($game.Player.Wagons.Kind -join ',')
            Category=$game.Player.Category; Level=$game.Level; Region=$game.Region; Enemy=$game.Route.Category
            Group='career'; Delay=0; Occupancy=2; Construction=$false
        }
        $result=Invoke-BalanceCase $spec $game
        if ($result.Timeout) { [void](Stop-BattleRetreat $game) }
        else {
            [void](Complete-Battle -Game $game -Quiet)
            if ($result.Win) { $current=$target }
        }
    }
    [pscustomobject]@{
        Seed=$Seed; Battles=$battleNumber-1; FirstPurchase=$firstPurchase; RE=$milestones.RE; IR=$milestones.IR; IC=$milestones.IC
        Category=$game.Player.Category; Wins=$game.Wins; Losses=$game.Losses; Level=$game.Level; CHF=$game.Player.Money
        Reputation=$game.Reputation; Destinations=@($game.VisitedStations).Count; Bosses=@($game.Economy.DefeatedBossRegions).Count
        Blocker=(Format-EvolutionRequirements $game)
    }
}
