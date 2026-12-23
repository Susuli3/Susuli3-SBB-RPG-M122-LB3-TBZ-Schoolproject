#requires -Version 7.6
<#
Gemeinsame Shop-Optionen und Preisübersicht.
Preise werden neu aus Wirtschaft und Datentabellen gelesen.
#>
function New-DepotOption([string]$Key, [string]$Name, [string]$PriceText, [string]$Description) {
    return [pscustomobject]@{
        Taste = '[' + $Key + ']'
        Artikel = $Name
        Preis = $PriceText
        Wirkung = $Description
    }
}

# Bestätigung und Kauf verwenden dieselbe Zuordnung der internen Produkttasten.
function Get-ShopPriceKey([string]$Key) {
    if ($script:ShopDefinition.Wagen.Contains($Key)) { return $script:ShopDefinition.Wagen[$Key] }
    return $script:ShopDefinition.Verbesserungen[$Key]
}

# Preise werden zur Laufzeit aus dem aktuellen Wirtschafts- und Zugzustand abgeleitet.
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

    }
}
