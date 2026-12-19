#requires -Version 7.6
<#
Markt: Preis = Basispreis * Stufenmultiplikator * Nachfragefaktor.
Verträge verändern nur den Endpreis. Keines dieser Systeme verändert
beim blossen Öffnen des Shops den Spielstand.
#>
function Add-EconomyField($Object, [string]$Name, $Default) {
    if ($null -eq $Object.PSObject.Properties[$Name]) {
        $Object | Add-Member -NotePropertyName $Name -NotePropertyValue $Default
    }
}

# Fehlende Wirtschaftsattribute werden ergänzt, damit alte Spielstände nicht neu angefangen werden müssen.
function Initialize-EconomyState($Game) {
    if ($null -eq $Game.PSObject.Properties['Economy'] -or $null -eq $Game.Economy) {
        $Game | Add-Member -NotePropertyName Economy -NotePropertyValue ([pscustomobject]@{}) -Force
    }
    $economy = $Game.Economy
    Add-EconomyField $economy 'Demand' ([pscustomobject]@{})
    Add-EconomyField $economy 'Stock' ([pscustomobject]@{})
    foreach ($productIdentifier in @('Second','First','Restaurant','Doppelstock','Compliance','BahnhofJoker','Traktion','Energie')) {
        Add-EconomyField $economy.Demand $productIdentifier 0
    }
    foreach ($productIdentifier in @('Second','First','Restaurant')) {
        Add-EconomyField $economy.Stock $productIdentifier ([int]$script:EconomyRules.Stock[$productIdentifier])
    }
    Add-EconomyField $economy 'CompletedBattles' 0
    Add-EconomyField $economy 'LootMisses' 0
    Add-EconomyField $economy 'CoolingSingle' 0
    Add-EconomyField $economy 'CoolingAll' 0
    Add-EconomyField $economy 'ActiveContract' $null
    Add-EconomyField $economy 'ActiveBenefit' $null
    Add-EconomyField $economy 'DefeatedBossRegions' @()
    Add-EconomyField $Game 'Reputation' 0
    Add-EconomyField $Game 'Region' 'Mittelland'
    Add-EconomyField $Game 'UnlockedRegions' @('Mittelland')
    Add-EconomyField $Game 'VisitedStations' @()
    Add-EconomyField $Game 'CompletedRoutes' ([pscustomobject]@{})
    Add-EconomyField $Game 'CurrentStation' ''
    Add-EconomyField $Game 'RouteCompleted' $false
    Add-EconomyField $Game 'NextBattleBoss' $false
    Add-EconomyField $Game.Player 'TraktionLevel' 0
    Add-EconomyField $Game.Player 'EnergieLevel' 0
    return $Game
}

# Die Bestandsabfrage trennt den Händlervorrat von den bereits gekauften Wagen des Spielers.
function Get-ShopStock($Game, [string]$Id) {
    [void](Initialize-EconomyState $Game)
    if ($null -eq $Game.Economy.Stock.PSObject.Properties[$Id]) { return -1 }
    return [int]$Game.Economy.Stock.$Id
}

function Get-ShopPrice($Game, [string]$Id, [int]$BasePrice, [int]$UpgradeLevel = 0) {
    [void](Initialize-EconomyState $Game)
    if ($null -eq $Game.Economy.Demand.PSObject.Properties[$Id]) {
        throw ((Get-GameText 'Markt.UnbekannteWarenId') + $Id)
    }
    $growth = 1.0 + ([double]$script:EconomyRules.DemandGrowthPercent / 100.0)
    $demand = [Math]::Max(0, [int]$Game.Economy.Demand.$Id)
    $levelGrowth = 1.0 + ([double]$script:EconomyRules.UpgradeGrowthPercent / 100.0)
    $upgrades = [Math]::Pow($levelGrowth, [Math]::Max(0, $UpgradeLevel))
    $regular = [int][Math]::Round($BasePrice * $upgrades * [Math]::Pow($growth, $demand), 0, [MidpointRounding]::AwayFromZero)
    $benefit = $Game.Economy.ActiveBenefit
    if ($null -ne $benefit -and [int]$benefit.RemainingPurchases -gt 0 -and
        ($benefit.Product -eq '*' -or $benefit.Product -eq $Id)) {
        if ([int]$benefit.FixedPrice -gt 0) { $regular = [Math]::Min($regular, [int]$benefit.FixedPrice) }
        if ([int]$benefit.DiscountPercent -gt 0) {
            $regular = [int][Math]::Round($regular * (100 - [int]$benefit.DiscountPercent) / 100.0, 0, [MidpointRounding]::AwayFromZero)
        }
    }
    return [Math]::Max(1, $regular)
}

# Die Kosten werden aus dem Upgradezustand abgeleitet und nicht aus einer sichtbaren Produktkarte.
function Get-UpgradePrice($Game, [string]$Id, [int]$CurrentLevel) {
    if (-not $script:EconomyRules.Upgrades.ContainsKey($Id)) { throw (Get-GameText 'Markt.UnbekanntesUpgrade') }
    $base = [int]$script:EconomyRules.Upgrades[$Id].BasePrice
    return (Get-ShopPrice $Game $Id $base $CurrentLevel)
}

function Get-UpgradeMaximum($Game, [string]$Id) {
    if (-not $script:EconomyRules.Upgrades.ContainsKey($Id)) { throw (Get-GameText 'Markt.UnbekanntesUpgrade') }
    $category = [string]$Game.Player.Category
    return [int]$script:EconomyRules.Upgrades[$Id].MaxByCategory[$category]
}

function Complete-MarketPurchase($Game, [string]$Id) {
    [void](Initialize-EconomyState $Game)
    if ($null -ne $Game.Economy.Stock.PSObject.Properties[$Id]) {
        if ([int]$Game.Economy.Stock.$Id -le 0) { throw (Get-GameText 'Markt.AusverkaufterArtikelDarfNichtGekauftWerden') }
        $Game.Economy.Stock.$Id = [int]$Game.Economy.Stock.$Id - 1
    }
    $Game.Economy.Demand.$Id = [int]$Game.Economy.Demand.$Id + 1
    $benefit = $Game.Economy.ActiveBenefit
    if ($null -ne $benefit -and [int]$benefit.RemainingPurchases -gt 0 -and
        ($benefit.Product -eq '*' -or $benefit.Product -eq $Id)) {
        $benefit.RemainingPurchases = [int]$benefit.RemainingPurchases - 1
        if ([int]$benefit.RemainingPurchases -le 0) { $Game.Economy.ActiveBenefit = $null }
    }
}

function Complete-WagonResale($Game, [int]$Index, [int]$BasePrice, [int]$DoubleDeckBasePrice) {
    [void](Initialize-EconomyState $Game)
    $stored = @($Game.Player.OwnedWagons)
    if ($Index -lt 0 -or $Index -ge $stored.Count) { return 0 }
    $wagon = $stored[$Index]
    if ($wagon.StarterWagon -and $Game.Wins -eq 0) { return 0 }
    if ($null -eq $Game.Economy.Stock.PSObject.Properties[[string]$wagon.Kind]) { return 0 }
    $value = $BasePrice
    if ([int]$wagon.Decks -gt 1) { $value += $DoubleDeckBasePrice }
    $resale = [int][Math]::Floor($value * [double]$script:EconomyRules.ResalePercent / 100.0)
    $remaining = @()
    for ($storedWagonIndex = 0; $storedWagonIndex -lt $stored.Count; $storedWagonIndex++) { if ($storedWagonIndex -ne $Index) { $remaining += $stored[$storedWagonIndex] } }
    $Game.Player.OwnedWagons = @($remaining)
    $Game.Player.Money = [int]$Game.Player.Money + $resale
    $productIdentifier = [string]$wagon.Kind
    $Game.Economy.Stock.$productIdentifier = [int]$Game.Economy.Stock.$productIdentifier + 1
    $Game.Economy.Demand.$productIdentifier = [Math]::Max(0, [int]$Game.Economy.Demand.$productIdentifier - 1)
    return $resale
}

function Complete-BattleMarketCycle($Game) {
    [void](Initialize-EconomyState $Game)
    $market = $Game.Economy
    $market.CompletedBattles = [int]$market.CompletedBattles + 1
    if (($market.CompletedBattles % [int]$script:EconomyRules.StockRestockEveryBattles) -eq 0) {
        foreach ($productIdentifier in @('Second','First','Restaurant')) {
            $market.Stock.$productIdentifier = [Math]::Max([int]$market.Stock.$productIdentifier, [int]$script:EconomyRules.Stock[$productIdentifier])
        }
    }
    if (($market.CompletedBattles % [int]$script:EconomyRules.DemandRecoveryEveryBattles) -eq 0) {
        foreach ($property in @($market.Demand.PSObject.Properties)) {
            $property.Value = [Math]::Max(0, [int]$property.Value - 1)
        }
    }
}

function Use-MarketCooling($Game, [string]$Type, [string]$Product = '') {
    [void](Initialize-EconomyState $Game)
    $market = $Game.Economy
    if ($Type -eq 'Einzel') {
        if ($market.CoolingSingle -lt 1 -or $null -eq $market.Demand.PSObject.Properties[$Product]) { return $false }
        if ([int]$market.Demand.$Product -le 0) { return $false }
        $market.Demand.$Product = [Math]::Max(0, [int]$market.Demand.$Product - [int]$script:EconomyRules.SingleCoolingPoints)
        $market.CoolingSingle--
        return $true
    }
    if ($Type -eq 'Alle') {
        if ($market.CoolingAll -lt 1) { return $false }
        $anyDemand = @($market.Demand.PSObject.Properties | Where-Object { [int]$_.Value -gt 0 }).Count
        if ($anyDemand -eq 0) { return $false }
        foreach ($property in @($market.Demand.PSObject.Properties)) {
            $property.Value = [Math]::Max(0, [int]$property.Value - [int]$script:EconomyRules.GlobalCoolingPoints)
        }
        $market.CoolingAll--
        return $true
    }
    return $false
}

function Roll-MarketLoot($Game, [int]$Roll = 0, [int]$TypeRoll = 0) {
    [void](Initialize-EconomyState $Game)
    $market = $Game.Economy
    if ($Roll -le 0) { $Roll = Get-Random -Minimum 1 -Maximum 101 }
    $eligible = ($Roll -le [int]$script:EconomyRules.MarketDropPercent -or
        [int]$market.LootMisses -ge [int]$script:EconomyRules.DropGuaranteeAfterMisses)
    if (-not $eligible) {
        $market.LootMisses = [int]$market.LootMisses + 1
        return ''
    }
    $market.LootMisses = 0
    if ($TypeRoll -le 0) { $TypeRoll = Get-Random -Minimum 1 -Maximum 101 }
    if ($TypeRoll -le 70) {
        $market.CoolingSingle = [int]$market.CoolingSingle + 1
        return 'Nachschublieferung'
    }
    $market.CoolingAll = [int]$market.CoolingAll + 1
    return 'Marktberuhigung'
}
