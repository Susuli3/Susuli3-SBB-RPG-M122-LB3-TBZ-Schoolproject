#requires -Version 7.6
# Gesamtes Sortiment, Preise und Kaufaktionen auf einer Seite.

# Jede Wiederholung liest Preise und Bestand neu, damit ein vorheriger Kauf sofort im nächsten Bildschirm erscheint.
function Start-ShopLoop($Game) {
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
        Write-GameMessage ''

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
            New-DepotOption '4' (Get-GameText 'Produkte.Doppelstock') ((Get-GameText 'DepotMenue.Chf') + $prices.Doppelstock) $(if ($player.Category -eq 'S') { 'Gesperrt · ab RegioExpress' } else { [string]$script:DepotUpgrades.Doppelstock.ShopDescription })
            New-DepotOption '5' (Get-GameText 'Produkte.Compliance') $(if ($player.InspectorUpgrade -ge $maximumComplianceLevel) { (Get-GameText 'DepotMenue.Maximum') } else { (Get-GameText 'DepotMenue.Chf') + $prices.Compliance }) ([string]$script:DepotUpgrades.Compliance.ShopDescription)
            New-DepotOption '6' (Get-GameText 'Produkte.BahnhofJoker') $(if ($Game.StationUnlocked) { (Get-GameText 'DepotMenue.Erworben') } else { (Get-GameText 'DepotMenue.Chf') + $prices.BahnhofJoker }) ([string]$script:DepotUpgrades.BahnhofJoker.ShopDescription)
            New-DepotOption '7' (Get-GameText 'DepotMenue.ZugEvolution') $(if ($nextEvolution.Available) { (Get-GameText 'DepotMenue.Chf') + $prices.ZugEvolution } else { (Get-GameText 'DepotMenue.Maximum') }) $(if ($nextEvolution.Available) { $nextEvolution.Result + ' · ' + (Format-EvolutionRequirements $Game) } else { [string]$nextEvolution.Description })
            New-DepotOption '8' (Get-GameText 'DepotMenue.Traktionsantrieb') $(if ($player.TraktionLevel -ge $maximumTractionLevel) { (Get-GameText 'DepotMenue.Maximum') } else { (Get-GameText 'DepotMenue.Chf') + $prices.Traktion }) ((Get-GameText 'DepotMenue.5AngriffJeStufeStufe01') -f $player.TraktionLevel, $maximumTractionLevel)
        )
        Show-Subsection (Get-GameText 'DepotMenue.ShopWagenKaufen')
        Show-WagonCatalogue $wagonOptions
        Write-GameMessage ((Get-GameText 'Visual.BestandHinweis') -f @($player.OwnedWagons).Count)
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
        if ($choice -eq 'M') { Show-ShopMarketMenu $Game; continue }
        if ($choice -eq 'K') { Show-ShopContractMenu $Game; continue }
        if ($choice -match '^[1-8]$') {
            $priceKey = if ($choice -in @('1','2','3')) { $script:ShopDefinition.Wagen[$choice] }
                else { @('Doppelstock','Compliance','BahnhofJoker','ZugEvolution','Traktion')[[int]$choice - 4] }
            $amount = $prices.$priceKey
            $ask = $script:Prefs.Purchase -eq 'Immer' -or ($script:Prefs.Purchase -eq 'Ab CHF 100' -and $amount -ge 100)
            if ($ask -and $amount -gt 0 -and $player.Money -ge $amount) {
                Clear-ScreenSafe
                $article = ($wagonOptions + $upgradeOptions)[[int]$choice - 1]
                if (-not (Read-SafeConfirmation ("$($article.Artikel) für CHF $amount kaufen?"))) { continue }
            }
            $wagonIndex = -1
            if ($choice -eq '4') {
                Show-Train $player
                $answer = Read-WagonSelection -Wagons @($player.Wagons) -Prompt 'Wagen für Doppelstock wählen'
                if ($answer -eq '0') { continue }
                $wagonIndex = ConvertTo-SelectionIndex -Text $answer -Count @($player.Wagons).Count
            }
            $purchaseResult = Invoke-ShopPurchase -Game $Game -ProductKey $choice -WagonIndex $wagonIndex
            $message = $purchaseResult.Message
            if ($purchaseResult.Success) {
                Add-GameLog $Game $message
                Save-Game $Game
                if ($choice -eq '7' -and $script:Prefs.Evolution -eq 'Ein') {
                    Clear-ScreenSafe
                    Show-DepartureScene $player
                    Show-TrainArt $player
                }
            }
            Write-GameMessage $message
            Wait-GameConfirmation (Get-GameText 'DepotMenue.ZuruckZumShopEnter')
            continue
        }
        switch ($choice) {
            'D' {
                Clear-ScreenSafe
                Show-Section (Get-GameText 'DepotMenue.Wagendetails')
                Show-WagonGrid $player
                $number = 1
                foreach ($wagon in @($player.Wagons)) {
                    Show-InlineFields -Fields @(((Get-GameText 'DepotMenue.Wagen01') -f $number, (Get-WagonEffectText $wagon)))
                    $number++
                }
                Wait-GameConfirmation
                continue
            }
            '0' { Save-Game $Game; return }
            default { $message = (Get-GameText 'DepotMenue.UngultigeEingabe') }
        }
        if ($message) { Write-GameMessage $message }
        Wait-GameConfirmation (Get-GameText 'DepotMenue.ZuruckZumShopEnter')
    }
}
