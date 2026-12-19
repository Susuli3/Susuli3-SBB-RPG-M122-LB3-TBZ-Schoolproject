#requires -Version 7.6
<#
Depot-Shop (v0.10): Nachfrage, Warenbestand, Upgrades, Evolutionen.
Preise werden immer neu aus Wirtschaft + Datentabellen gelesen.
Die Auswahl bleibt ein normales CUI-Menü mit dynamischer Ausrichtung.
#>
function New-DepotOption([string]$Key, [string]$Name, [string]$PriceText, [string]$Description) {
    return [pscustomobject]@{
        Taste = '[' + $Key + ']'
        Artikel = $Name
        Preis = $PriceText
        Wirkung = $Description
    }
}

function Show-DepotOptions([object[]]$Options, [object[]]$AllOptions) {
    Show-MenuOptions -Options $Options -WidthOptions $AllOptions
}

function Get-ShopPrices($Game) {
    $player = $Game.Player
    $nextEvolution = Get-NextTrainEvolution $player
    return [pscustomobject]@{
        Second = Get-ShopPrice $Game 'Second' ([int]((Get-WagonDefinition 'Second').Price))
        First = Get-ShopPrice $Game 'First' ([int]((Get-WagonDefinition 'First').Price))
        Restaurant = Get-ShopPrice $Game 'Restaurant' ([int]((Get-WagonDefinition 'Restaurant').Price))
        Doppelstock = Get-ShopPrice $Game 'Doppelstock' ([int]$script:DepotUpgrades.Doppelstock.Price)
        Compliance = Get-ShopPrice $Game 'Compliance' ([int]$script:DepotUpgrades.Compliance.Price) ([int]$player.InspectorUpgrade)
        BahnhofJoker = Get-ShopPrice $Game 'BahnhofJoker' ([int]$script:DepotUpgrades.BahnhofJoker.Price)
        ZugEvolution = [int]$nextEvolution.Cost
        Traktion = Get-UpgradePrice $Game 'Traktion' ([int]$player.TraktionLevel)
        Energie = Get-UpgradePrice $Game 'Energie' ([int]$player.EnergieLevel)
    }
}

function Shop-MarketMenu($Game) {
    while ($true) {
        Clear-ScreenSafe
        Show-Section (Get-GameText 'DepotMenue.MarktNachfrageUndLieferungen')
        Show-InlineFields -Fields @(
            ((Get-GameText 'DepotMenue.Nachschublieferungen0') -f $Game.Economy.CoolingSingle)
            ((Get-GameText 'DepotMenue.Marktberuhigungen0') -f $Game.Economy.CoolingAll)
        )
        Say (Get-GameText 'DepotMenue.LieferantenFullenWarenbestandeNachJedemZweitenKampf')
        Say (Get-GameText 'DepotMenue.NachschubReduziertDenNachfrageaufschlagNichtDenBasispreis')
        Say ''
        Show-Subsection (Get-GameText 'DepotMenue.AktuelleWarennachfrage')
        $codes = @('Second','First','Restaurant','Doppelstock','Compliance','BahnhofJoker','Traktion','Energie')
        for ($i=0; $i -lt $codes.Count; $i++) {
            $code = $codes[$i]
            Say ((Get-GameText 'DepotMenue.012Nachfragepunkte') -f ($i+1), (Get-GameText ('Produkte.' + $code)), $Game.Economy.Demand.$code)
        }
        Say ''
        Show-MenuOption 'A' (Get-GameText 'DepotMenue.MarktberuhigungAlleProdukte1Nachfrage')
        Show-MenuOption 'H' (Get-GameText 'Hauptmenue.Spielhandbuch')
        Show-MenuOption '0' (Get-GameText 'DepotMenue.ZuruckZumShop')
        $choice = Read-Choice (Get-GameText 'DepotMenue.Markt')
        if ($choice -eq '0') { return }
        if ($choice -eq 'H') { Show-GameHelp 'Markt'; continue }
        $success = $false
        if ($choice -eq 'A') { $success = Use-MarketCooling $Game 'Alle' }
        elseif ($choice -match '^[1-8]$') { $success = Use-MarketCooling $Game 'Einzel' $codes[[int]$choice - 1] }
        if ($success) {
            Say (Get-GameText 'DepotMenue.MarktberuhigungErfolgreichEingesetzt')
            Save-Game $Game
        }
        else { Say (Get-GameText 'DepotMenue.KeinePassendeLieferungOderNachfrageVorhanden') }
        Pause-Info
    }
}

function Shop-ContractMenu($Game) {
    while ($true) {
        Clear-ScreenSafe
        Show-Section (Get-GameText 'DepotMenue.Lieferantenauftrage')
        Show-InlineFields -Fields @(((Get-GameText 'DepotMenue.Reputation0100') -f $Game.Reputation))
        if ($null -ne $Game.Economy.ActiveContract) {
            $active = $Game.Economy.ActiveContract
            Say ((Get-GameText 'DepotMenue.LaufenderAuftrag0Fortschritt1') -f $active.Id, $active.Progress)
        }
        if ($null -ne $Game.Economy.ActiveBenefit) {
            $benefit = $Game.Economy.ActiveBenefit
            Say ((Get-GameText 'DepotMenue.AktiverVorteil01KaufeVerbleibend') -f $benefit.Id, $benefit.RemainingPurchases)
        }
        Say ''
        $catalog = @(Get-ContractCatalog)
        for ($i = 0; $i -lt $catalog.Count; $i++) {
            $entry = $catalog[$i]
            Show-MenuOption ([string]($i+1)) ($entry.Name + (Get-GameText 'DepotMenue.Ruf') + $entry.MinimumReputation + ')')
            Say ('        ' + $entry.Description)
        }
        Show-MenuOption 'H' (Get-GameText 'Hauptmenue.Spielhandbuch')
        Show-MenuOption '0' (Get-GameText 'DepotMenue.ZuruckZumShop')
        $choice = Read-Choice (Get-GameText 'DepotMenue.Auftrag')
        if ($choice -eq '0') { return }
        if ($choice -eq 'H') { Show-GameHelp 'Vertraege'; continue }
        $index = -1
        if ($choice -match '^\d+$') { $index = [int]$choice - 1 }
        if ($index -lt 0 -or $index -ge $catalog.Count) {
            Say (Get-GameText 'DepotMenue.UngultigeAuswahl')
        }
        elseif (Start-SupplierContract $Game $catalog[$index].Id) {
            Say ((Get-GameText 'DepotMenue.AuftragAngenommen') + $catalog[$index].Name)
            Save-Game $Game
        }
        else { Say (Get-GameText 'DepotMenue.NochNichtVerfugbarOderBereitsVertragVorteil') }
        Pause-Info
    }
}

# Einstieg: Maximal vier Kategorien statt elf Kaufaktionen auf einer Seite.
function Shop-Loop($Game) {
    while ($true) {
        Clear-ScreenSafe
        Show-Section (Get-GameText 'DepotMenue.ShopWasBrauchstDu')
        Show-QuickTrainSummary $Game.Player
        Say ''
        Show-MenuOption '1' (Get-GameText 'DepotMenue.WagenKaufenLandenZunachstImLager')
        Show-MenuOption '2' (Get-GameText 'DepotMenue.ZugVerbessernDauerhafteUpgrades')
        Show-MenuOption '3' (Get-GameText 'DepotMenue.MarktlagerNachfragepreiseSenken')
        Show-MenuOption '4' (Get-GameText 'DepotMenue.LieferantenvertrageFreiwilligeAuftrage')
        Show-MenuOption 'H' (Get-GameText 'DepotMenue.SpielhandbuchShop')
        Show-MenuOption '0' (Get-GameText 'DepotMenue.ZuruckZumDepot')
        $choice = Read-Choice (Get-GameText 'DepotMenue.Shopkategorie')
        switch ($choice) {
            '1' { Shop-CategoryLoop $Game 'Wagen' }
            '2' { Shop-CategoryLoop $Game 'Upgrades' }
            '3' { Shop-MarketMenu $Game }
            '4' { Shop-ContractMenu $Game }
            'H' { Show-GameHelp 'Shop' }
            '0' { return }
            default { Say (Get-GameText 'DepotMenue.BitteEineAngezeigteTasteEingeben'); Pause-Info }
        }
    }
}

function Shop-CategoryLoop($Game, [string]$Category) {
    while ($true) {
        [void](Update-SaveSchema $Game)
        $player = $Game.Player
        $prices = Get-ShopPrices $Game
        $nextEvolution = Get-NextTrainEvolution $player
        $maxCompliance = [int]$script:DepotUpgrades.Compliance.MaxLevel
        $maxTraction = Get-UpgradeMaximum $Game 'Traktion'
        $maxEnergy = Get-UpgradeMaximum $Game 'Energie'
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

        $wagonOptions = @(
            New-DepotOption '1' (Get-GameText 'Produkte.Second') ((Get-GameText 'DepotMenue.Chf') + $prices.Second) ((Get-GameText 'DepotMenue.Bestand') + (Get-ShopStock $Game 'Second') + ' | ' + (Get-WagonDefinition 'Second').ShopDescription)
            New-DepotOption '2' (Get-GameText 'Produkte.First') ((Get-GameText 'DepotMenue.Chf') + $prices.First) ((Get-GameText 'DepotMenue.Bestand') + (Get-ShopStock $Game 'First') + ' | ' + (Get-WagonDefinition 'First').ShopDescription)
            New-DepotOption '3' (Get-GameText 'Produkte.Restaurant') ((Get-GameText 'DepotMenue.Chf') + $prices.Restaurant) ((Get-GameText 'DepotMenue.Bestand') + (Get-ShopStock $Game 'Restaurant') + ' | ' + (Get-WagonDefinition 'Restaurant').ShopDescription)
        )
        $upgradeOptions = @(
            New-DepotOption '4' (Get-GameText 'Produkte.Doppelstock') ((Get-GameText 'DepotMenue.Chf') + $prices.Doppelstock) ([string]$script:DepotUpgrades.Doppelstock.ShopDescription)
            New-DepotOption '5' (Get-GameText 'Produkte.Compliance') $(if ($player.InspectorUpgrade -ge $maxCompliance) { (Get-GameText 'DepotMenue.Maximum') } else { (Get-GameText 'DepotMenue.Chf') + $prices.Compliance }) ([string]$script:DepotUpgrades.Compliance.ShopDescription)
            New-DepotOption '6' (Get-GameText 'Produkte.BahnhofJoker') $(if ($Game.StationUnlocked) { (Get-GameText 'DepotMenue.Erworben') } else { (Get-GameText 'DepotMenue.Chf') + $prices.BahnhofJoker }) ([string]$script:DepotUpgrades.BahnhofJoker.ShopDescription)
            New-DepotOption '7' (Get-GameText 'DepotMenue.ZugEvolution') $(if ($nextEvolution.Available) { (Get-GameText 'DepotMenue.Chf') + $prices.ZugEvolution } else { (Get-GameText 'DepotMenue.Maximum') }) ([string]$nextEvolution.Description)
            New-DepotOption '8' (Get-GameText 'DepotMenue.Traktionsantrieb') $(if ($player.TraktionLevel -ge $maxTraction) { (Get-GameText 'DepotMenue.Maximum') } else { (Get-GameText 'DepotMenue.Chf') + $prices.Traktion }) ((Get-GameText 'DepotMenue.5AngriffJeStufeStufe01') -f $player.TraktionLevel, $maxTraction)
            New-DepotOption '9' (Get-GameText 'DepotMenue.Energiereserve') $(if ($player.EnergieLevel -ge $maxEnergy) { (Get-GameText 'DepotMenue.Maximum') } else { (Get-GameText 'DepotMenue.Chf') + $prices.Energie }) ((Get-GameText 'DepotMenue.1MaximaleEnergieJeStufeStufe0') -f $player.EnergieLevel, $maxEnergy)
        )
        if ($Category -eq 'Wagen') {
            Show-DepotOptions $wagonOptions $wagonOptions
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
                if ($player.InspectorUpgrade -ge $maxCompliance) { $message = (Get-GameText 'DepotMenue.ComplianceBereitsMaximal') }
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
                if ($player.TraktionLevel -ge $maxTraction) { $message = (Get-GameText 'DepotMenue.TraktionsantriebFurDieseZugklasseMaximal') }
                elseif (Buy-Item $Game $prices.Traktion) {
                    $player.TraktionLevel = [int]$player.TraktionLevel + 1
                    Complete-MarketPurchase $Game 'Traktion'
                    $message = (Get-GameText 'DepotMenue.TraktionsantriebAufStufe') + $player.TraktionLevel + (Get-GameText 'DepotMenue.Verbessert')
                }
            }
            '9' {
                if ($player.EnergieLevel -ge $maxEnergy) { $message = (Get-GameText 'DepotMenue.EnergiereserveFurDieseZugklasseMaximal') }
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
