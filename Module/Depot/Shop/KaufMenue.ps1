#requires -Version 7.6
# Gesamtes Sortiment, Preise und Kaufaktionen auf einer Seite.

function Shop-Loop($Game) {
    while ($true) {
        [void](Update-SaveSchema $Game)
        $player = $Game.Player
        $prices = Get-ShopPrices $Game
        $nextEvolution = Get-NextTrainEvolution $player
        $maximumComplianceLevel = [int]$script:DepotUpgrades.Compliance.MaxLevel
        $maximumTractionLevel = Get-UpgradeMaximum $Game 'Traktion'
        Clear-ScreenSafe
        Show-SceneHeader (Get-GameText 'DepotMenue.ShopWasBrauchstDu') 'Shop'
        Show-QuickTrainSummary $player
        Show-InlineFields -Fields @(
            ((Get-GameText 'Visual.ShopRuf') -f $Game.Reputation)
            ((Get-GameText 'Visual.ShopMarktKaempfe') -f $Game.Economy.CompletedBattles)
        )
        Say ''

        $wagonOptions = @(foreach ($wagonOptionKey in ($script:ShopDefinition.Wagen.Keys | Sort-Object)) {
            $wagonType = $script:ShopDefinition.Wagen[$wagonOptionKey]
            $wagonPrice = (Get-GameText 'DepotMenue.Chf') + $prices.$wagonType
            $wagonDescription = (Get-GameText 'DepotMenue.Bestand') + (Get-ShopStock $Game $wagonType) +
                ' | ' + (Get-WagonDefinition $wagonType).ShopDescription
            $product = New-DepotOption $wagonOptionKey (Get-GameText "Produkte.$wagonType") $wagonPrice $wagonDescription
            $stock = Get-ShopStock $Game $wagonType
            $canBuy = $stock -gt 0 -and $player.Money -ge $prices.$wagonType
            $availability = if ($stock -le 0) { Get-GameText 'Visual.Ausverkauft' } elseif (-not $canBuy) { Get-GameText 'Visual.ZuWenigGeld' } else { Get-GameText 'Visual.Kaufbar' }
            $product | Add-Member -NotePropertyName Kind -NotePropertyValue $wagonType
            $product | Add-Member -NotePropertyName CanBuy -NotePropertyValue $canBuy
            $product | Add-Member -NotePropertyName Availability -NotePropertyValue $availability
            $product
        })
        $upgradeOptions = @(
            New-DepotOption '4' (Get-GameText 'Produkte.Doppelstock') ((Get-GameText 'DepotMenue.Chf') + $prices.Doppelstock) ([string]$script:DepotUpgrades.Doppelstock.ShopDescription)
            New-DepotOption '5' (Get-GameText 'Produkte.Compliance') $(if ($player.InspectorUpgrade -ge $maximumComplianceLevel) { (Get-GameText 'DepotMenue.Maximum') } else { (Get-GameText 'DepotMenue.Chf') + $prices.Compliance }) ([string]$script:DepotUpgrades.Compliance.ShopDescription)
            New-DepotOption '6' (Get-GameText 'Produkte.BahnhofJoker') $(if ($Game.StationUnlocked) { (Get-GameText 'DepotMenue.Erworben') } else { (Get-GameText 'DepotMenue.Chf') + $prices.BahnhofJoker }) ([string]$script:DepotUpgrades.BahnhofJoker.ShopDescription)
            New-DepotOption '7' (Get-GameText 'DepotMenue.ZugEvolution') $(if ($nextEvolution.Available) { (Get-GameText 'DepotMenue.Chf') + $prices.ZugEvolution } else { (Get-GameText 'DepotMenue.Maximum') }) ([string]$nextEvolution.Description)
            New-DepotOption '8' (Get-GameText 'DepotMenue.Traktionsantrieb') $(if ($player.TraktionLevel -ge $maximumTractionLevel) { (Get-GameText 'DepotMenue.Maximum') } else { (Get-GameText 'DepotMenue.Chf') + $prices.Traktion }) ((Get-GameText 'DepotMenue.5AngriffJeStufeStufe01') -f $player.TraktionLevel, $maximumTractionLevel)
        )
        Show-Subsection (Get-GameText 'DepotMenue.ShopWagenKaufen')
        Show-WagonCatalogue $wagonOptions
        Say ((Get-GameText 'Visual.BestandHinweis') -f @($player.OwnedWagons).Count)
        Show-Subsection (Get-GameText 'DepotMenue.ShopZugVerbessern')
        Show-ProductCards $upgradeOptions
        Show-Subsection (Get-GameText 'Visual.ShopMarktVertraege')
        Show-MenuGrid ([ordered]@{
            'M' = (Get-GameText $script:ShopDefinition.Kategorien['3'])
            'K' = (Get-GameText $script:ShopDefinition.Kategorien['4'])
            'D' = (Get-GameText 'DepotMenue.WagendetailsMontierteWagen')
            'H' = (Get-GameText 'DepotMenue.SpielhandbuchShop')
            '0' = (Get-GameText 'DepotMenue.ZuruckZumDepot')
        })
        $choice = Read-Choice (Get-GameText 'DepotMenue.Shop')
        $message = ''
        if ($choice -eq 'H') { Show-GameHelp 'Shop'; continue }
        if ($choice -eq 'M') { Shop-MarketMenu $Game; continue }
        if ($choice -eq 'K') { Shop-ContractMenu $Game; continue }
        switch ($choice) {
            '1' {
                if ((Get-ShopStock $Game 'Second') -le 0) { $message = (Get-GameText 'DepotMenue.2KlasseIstAusverkauft') }
                elseif (Buy-Item $Game $prices.Second) {
                    $player.OwnedWagons = @($player.OwnedWagons) + @(New-Wagon 'Second')
                    Complete-MarketPurchase $Game 'Second'
                    $message = (Get-GameText 'DepotMenue.2KlasseWagenGekauftUndImBestand')
                }
            }
            '2' {
                if ((Get-ShopStock $Game 'First') -le 0) { $message = (Get-GameText 'DepotMenue.1KlasseIstAusverkauft') }
                elseif (Buy-Item $Game $prices.First) {
                    $player.OwnedWagons = @($player.OwnedWagons) + @(New-Wagon 'First')
                    Complete-MarketPurchase $Game 'First'
                    $message = (Get-GameText 'DepotMenue.1KlasseWagenGekauftUndImBestand')
                }
            }
            '3' {
                if ((Get-ShopStock $Game 'Restaurant') -le 0) { $message = (Get-GameText 'DepotMenue.RestaurantwagenSindAusverkauft') }
                elseif (Buy-Item $Game $prices.Restaurant) {
                    $player.OwnedWagons = @($player.OwnedWagons) + @(New-Wagon 'Restaurant')
                    Complete-MarketPurchase $Game 'Restaurant'
                    $message = (Get-GameText 'DepotMenue.RestaurantwagenGekauftUndImBestandAbgelegt')
                }
            }
            '4' {
                Show-Train $player
                $answer = Read-Choice (Get-GameText 'DepotMenue.Wagennummer12KlasseNochEinstockig')
                if ($answer -match '^\d+$' -and [int]$answer -ge 1 -and [int]$answer -le @($player.Wagons).Count) {
                    $wagon = $player.Wagons[[int]$answer-1]
                    if ($wagon.Kind -ne 'Restaurant' -and [int]$wagon.Decks -eq 1) {
                        if (Buy-Item $Game $prices.Doppelstock) {
                            $wagon.Decks = 2
                            $wagon.Capacity = [int]$wagon.Capacity * 2
                            Complete-MarketPurchase $Game 'Doppelstock'
                            $message = (Get-GameText 'DepotMenue.DoppelstockErfolgreichEingebaut')
                        }
                    }
                    else { $message = (Get-GameText 'DepotMenue.DieserWagenKannNichtWeiterAufgestocktWerden') }
                }
                else { $message = (Get-GameText 'DepotMenue.UngultigeWagennummer') }
            }
            '5' {
                if ($player.InspectorUpgrade -ge $maximumComplianceLevel) { $message = (Get-GameText 'DepotMenue.ComplianceBereitsMaximal') }
                elseif (Buy-Item $Game $prices.Compliance) {
                    $player.InspectorUpgrade = [int]$player.InspectorUpgrade + 1
                    foreach ($wagon in @($player.Wagons) + @($player.OwnedWagons)) {
                        $wagon.InvalidTickets = [int][Math]::Floor($wagon.InvalidTickets * 0.75)
                    }
                    Complete-MarketPurchase $Game 'Compliance'
                    $message = (Get-GameText 'DepotMenue.ComplianceVerbessertWenigerSchwarzfahrerProRunde')
                }
            }
            '6' {
                if ($Game.StationUnlocked) { $message = (Get-GameText 'DepotMenue.BahnhofJokerBereitsFreigeschaltet') }
                elseif (Buy-Item $Game $prices.BahnhofJoker) {
                    $Game.StationUnlocked = $true
                    Complete-MarketPurchase $Game 'BahnhofJoker'
                    $message = (Get-GameText 'DepotMenue.BahnhofJokerFreigeschaltet')
                }
            }
            '7' {
                if (-not $nextEvolution.Available) { $message = (Get-GameText 'DepotMenue.HochsteZugklasseErreicht') }
                elseif (Buy-Item $Game $prices.ZugEvolution) {
                    $player.Category = $nextEvolution.NextCategory
                    $player.Name = $nextEvolution.NewName
                    $message = $nextEvolution.BuyMessage
                }
            }
            '8' {
                if ($player.TraktionLevel -ge $maximumTractionLevel) { $message = (Get-GameText 'DepotMenue.TraktionsantriebFurDieseZugklasseMaximal') }
                elseif (Buy-Item $Game $prices.Traktion) {
                    $player.TraktionLevel = [int]$player.TraktionLevel + 1
                    Complete-MarketPurchase $Game 'Traktion'
                    $message = (Get-GameText 'DepotMenue.TraktionsantriebAufStufe') + $player.TraktionLevel + (Get-GameText 'DepotMenue.Verbessert')
                }
            }
            'D' {
                Clear-ScreenSafe
                Show-Section (Get-GameText 'DepotMenue.Wagendetails')
                Show-WagonGrid $player
                $number = 1
                foreach ($wagon in @($player.Wagons)) {
                    Show-InlineFields -Fields @(((Get-GameText 'DepotMenue.Wagen01') -f $number, (Wagon-EffectText $wagon)))
                    $number++
                }
                Pause-Info
                continue
            }
            '0' { Save-Game $Game; return }
            default { $message = (Get-GameText 'DepotMenue.UngultigeEingabe') }
        }
        if ($message) {
            Say $message
            Add-GameLog $Game $message
        }
        Save-Game $Game
        Pause-Info (Get-GameText 'DepotMenue.ZuruckZumShopEnter')
    }
}
