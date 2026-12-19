#requires -Version 7.6
# Artikel, Preise und Kaufaktionen je Kategorie.

function Shop-CategoryLoop($Game, [string]$Category) {
    while ($true) {
        [void](Update-SaveSchema $Game)
        $player = $Game.Player
        $prices = Get-ShopPrices $Game
        $nextEvolution = Get-NextTrainEvolution $player
        $maximumComplianceLevel = [int]$script:DepotUpgrades.Compliance.MaxLevel
        $maximumTractionLevel = Get-UpgradeMaximum $Game 'Traktion'
        $maximumEnergyLevel = Get-UpgradeMaximum $Game 'Energie'
        Clear-ScreenSafe
        if ($Category -eq 'Wagen') {
            Show-Section (Get-GameText 'DepotMenue.ShopWagenKaufen')
            Say (Get-GameText 'DepotMenue.NachDemKaufDepotZugVerwaltenWagen')
        }
        else {
            Show-Section (Get-GameText 'DepotMenue.ShopZugVerbessern')
            Say (Get-GameText 'DepotMenue.VerbesserungenWirkenDauerhaftDuMusstSieNicht')
        }
        Show-QuickTrainSummary $player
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
            New-DepotOption '9' (Get-GameText 'DepotMenue.Energiereserve') $(if ($player.EnergieLevel -ge $maximumEnergyLevel) { (Get-GameText 'DepotMenue.Maximum') } else { (Get-GameText 'DepotMenue.Chf') + $prices.Energie }) ((Get-GameText 'DepotMenue.1MaximaleEnergieJeStufeStufe0') -f $player.EnergieLevel, $maximumEnergyLevel)
        )
        if ($Category -eq 'Wagen') {
            Show-WagonCatalogue $wagonOptions
            Say (Get-GameText 'Visual.KaufHinweis')
            Say ((Get-GameText 'Visual.BestandHinweis') -f @($player.OwnedWagons).Count)
            Say ''
            Show-MenuOption 'D' (Get-GameText 'DepotMenue.WagendetailsMontierteWagen')
        }
        else {
            Show-DepotOptions $upgradeOptions $upgradeOptions
        }
        Say ''
        Show-MenuOption 'H' (Get-GameText 'DepotMenue.SpielhandbuchShop')
        Show-MenuOption '0' (Get-GameText 'DepotMenue.ZuruckZuShopkategorien')
        $choice = Read-Choice (Get-GameText 'DepotMenue.Shop')
        $message = ''
        if ($choice -eq 'H') { Show-GameHelp $Category; continue }
        $allowedChoices = if ($Category -eq 'Wagen') {
            @('1','2','3','D','0')
        }
        else { @('4','5','6','7','8','9','0') }
        if ($choice -notin $allowedChoices) {
            Say (Get-GameText 'DepotMenue.BitteEineAufDieserSeiteAngezeigteTaste')
            Pause-Info
            continue
        }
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
            '9' {
                if ($player.EnergieLevel -ge $maximumEnergyLevel) { $message = (Get-GameText 'DepotMenue.EnergiereserveFurDieseZugklasseMaximal') }
                elseif (Buy-Item $Game $prices.Energie) {
                    $player.EnergieLevel = [int]$player.EnergieLevel + 1
                    $player.MaxEnergy = [int]$player.MaxEnergy + 1
                    $player.Energy = [int]$player.Energy + 1
                    Complete-MarketPurchase $Game 'Energie'
                    $message = (Get-GameText 'DepotMenue.EnergiereserveAufStufe') + $player.EnergieLevel + (Get-GameText 'DepotMenue.Verbessert')
                }
            }
            'M' { Shop-MarketMenu $Game; continue }
            'K' { Shop-ContractMenu $Game; continue }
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
