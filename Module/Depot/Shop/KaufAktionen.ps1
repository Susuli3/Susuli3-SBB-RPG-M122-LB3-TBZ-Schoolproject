#requires -Version 7.6
# Kaufregeln: keine Benutzereingabe, keine Darstellung, keine Speicherung.
# Kaufregeln gehören nicht zur Anzeige. Die Rückmeldung muss Erfolg oder Scheitern eindeutig ausweisen.
function Invoke-ShopPurchase {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [ValidateNotNull()] [pscustomobject] $Game,
        [Parameter(Mandatory)] [ValidateSet('1','2','3','4','5','6','7','8')] [string] $ProductKey,
        [int] $WagonIndex = -1
    )
    $player = $Game.Player
    $prices = Get-ShopPrices $Game
    $nextEvolution = Get-NextTrainEvolution $player
    $maximumComplianceLevel = [int]$script:DepotUpgrades.Compliance.MaxLevel
    $maximumTractionLevel = Get-UpgradeMaximum $Game 'Traktion'
    $purchaseSucceeded = $false
    $message = ''
    switch ($ProductKey) {
        '1' {
            if ((Get-ShopStock $Game 'Second') -le 0) { $message = (Get-GameText 'DepotMenue.2KlasseIstAusverkauft') }
            elseif (Buy-Item $Game $prices.Second -Quiet) {
                $purchaseSucceeded = $true
                $player.OwnedWagons = @($player.OwnedWagons) + @(New-Wagon 'Second')
                Complete-MarketPurchase $Game 'Second'
                $message = (Get-GameText 'DepotMenue.2KlasseWagenGekauftUndImBestand')
            }
        }
        '2' {
            if ((Get-ShopStock $Game 'First') -le 0) { $message = (Get-GameText 'DepotMenue.1KlasseIstAusverkauft') }
            elseif (Buy-Item $Game $prices.First -Quiet) {
                $purchaseSucceeded = $true
                $player.OwnedWagons = @($player.OwnedWagons) + @(New-Wagon 'First')
                Complete-MarketPurchase $Game 'First'
                $message = (Get-GameText 'DepotMenue.1KlasseWagenGekauftUndImBestand')
            }
        }
        '3' {
            if ((Get-ShopStock $Game 'Restaurant') -le 0) { $message = (Get-GameText 'DepotMenue.RestaurantwagenSindAusverkauft') }
            elseif (Buy-Item $Game $prices.Restaurant -Quiet) {
                $purchaseSucceeded = $true
                $player.OwnedWagons = @($player.OwnedWagons) + @(New-Wagon 'Restaurant')
                Complete-MarketPurchase $Game 'Restaurant'
                $message = (Get-GameText 'DepotMenue.RestaurantwagenGekauftUndImBestandAbgelegt')
            }
        }
        '4' {
            if ($player.Category -eq 'S') { $message = 'Doppelstock benötigt die RegioExpress-Evolution.'; break }
            if ($WagonIndex -ge 0 -and $WagonIndex -lt @($player.Wagons).Count) {
                $wagon = $player.Wagons[$WagonIndex]
                if ($wagon.Kind -ne 'Restaurant' -and [int]$wagon.Decks -eq 1) {
                    if (Buy-Item $Game $prices.Doppelstock -Quiet) {
                        $purchaseSucceeded = $true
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
            elseif (Buy-Item $Game $prices.Compliance -Quiet) {
                $purchaseSucceeded = $true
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
            elseif (Buy-Item $Game $prices.BahnhofJoker -Quiet) {
                $purchaseSucceeded = $true
                $Game.StationUnlocked = $true
                Complete-MarketPurchase $Game 'BahnhofJoker'
                $message = (Get-GameText 'DepotMenue.BahnhofJokerFreigeschaltet')
            }
        }
        '7' {
            if (-not $nextEvolution.Available) { $message = (Get-GameText 'DepotMenue.HochsteZugklasseErreicht') }
            elseif (-not (Get-EvolutionProgress $Game).Ready) { $message = Format-EvolutionRequirements $Game }
            elseif (Buy-Item $Game $prices.ZugEvolution -Quiet) {
                $purchaseSucceeded = $true
                $player.Category = $nextEvolution.NextCategory
                $player.Name = $nextEvolution.NewName
                $message = $nextEvolution.BuyMessage
            }
        }
        '8' {
            if ($player.TraktionLevel -ge $maximumTractionLevel) { $message = (Get-GameText 'DepotMenue.TraktionsantriebFurDieseZugklasseMaximal') }
            elseif (Buy-Item $Game $prices.Traktion -Quiet) {
                $purchaseSucceeded = $true
                $player.TraktionLevel = [int]$player.TraktionLevel + 1
                Complete-MarketPurchase $Game 'Traktion'
                $message = (Get-GameText 'DepotMenue.TraktionsantriebAufStufe') + $player.TraktionLevel + (Get-GameText 'DepotMenue.Verbessert')
            }
        }
    }
    if (-not $purchaseSucceeded -and -not $message) {
        $priceName = switch ($ProductKey) {
            '1' { 'Second' }; '2' { 'First' }; '3' { 'Restaurant' }; '4' { 'Doppelstock' }
            '5' { 'Compliance' }; '6' { 'BahnhofJoker' }; '7' { 'ZugEvolution' }; '8' { 'Traktion' }
        }
        $message = (Get-GameText 'DepotService.ZuTeuerBenotigtChf') + $prices.$priceName
    }
    return [pscustomobject]@{ Success = $purchaseSucceeded; ProductKey = $ProductKey; Message = $message }
}
