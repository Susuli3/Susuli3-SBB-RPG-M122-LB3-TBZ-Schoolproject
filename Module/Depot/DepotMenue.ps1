#requires -Version 5.1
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
        Show-Section 'MARKT - NACHFRAGE UND LIEFERUNGEN'
        Show-InlineFields -Fields @(
            ('Nachschublieferungen: {0}' -f $Game.Economy.CoolingSingle)
            ('Marktberuhigungen: {0}' -f $Game.Economy.CoolingAll)
        )
        Say '    Lieferanten füllen Warenbestände nach jedem zweiten Kampf auf.'
        Say '    Nachschub reduziert den Nachfrageaufschlag; nicht den Basispreis.'
        Say ''
        Show-Subsection 'AKTUELLE WARENNACHFRAGE'
        $codes = @('Second','First','Restaurant','Doppelstock','Compliance','BahnhofJoker','Traktion','Energie')
        for ($i=0; $i -lt $codes.Count; $i++) {
            $code = $codes[$i]
            Say ('    [{0}] {1}: {2} Nachfragepunkte' -f ($i+1), $code, $Game.Economy.Demand.$code)
        }
        Say ''
        Show-MenuOption 'A' 'Marktberuhigung: alle Produkte -1 Nachfrage'
        Show-MenuOption '0' 'Zurück zum Shop'
        $choice = Read-Choice '  Markt'
        if ($choice -eq '0') { return }
        $success = $false
        if ($choice -eq 'A') { $success = Use-MarketCooling $Game 'Alle' }
        elseif ($choice -match '^[1-8]$') { $success = Use-MarketCooling $Game 'Einzel' $codes[[int]$choice - 1] }
        if ($success) {
            Say 'Marktberuhigung erfolgreich eingesetzt.'
            Save-Game $Game
        }
        else { Say 'Keine passende Lieferung oder Nachfrage vorhanden.' }
        Pause-Info
    }
}

function Shop-ContractMenu($Game) {
    while ($true) {
        Clear-ScreenSafe
        Show-Section 'LIEFERANTENAUFTRÄGE'
        Show-InlineFields -Fields @(('Reputation: {0}/100' -f $Game.Reputation))
        if ($null -ne $Game.Economy.ActiveContract) {
            $active = $Game.Economy.ActiveContract
            Say ('    Laufender Auftrag: {0}, Fortschritt {1}' -f $active.Id, $active.Progress)
        }
        if ($null -ne $Game.Economy.ActiveBenefit) {
            $benefit = $Game.Economy.ActiveBenefit
            Say ('    Aktiver Vorteil: {0} | {1} Käufe verbleibend' -f $benefit.Id, $benefit.RemainingPurchases)
        }
        Say ''
        $catalog = @(Get-ContractCatalog)
        for ($i = 0; $i -lt $catalog.Count; $i++) {
            $entry = $catalog[$i]
            Show-MenuOption ([string]($i+1)) ($entry.Name + ' (Ruf ' + $entry.MinimumReputation + ')')
            Say ('        ' + $entry.Description)
        }
        Show-MenuOption '0' 'Zurück zum Shop'
        $choice = Read-Choice '  Auftrag'
        if ($choice -eq '0') { return }
        $index = -1
        if ($choice -match '^\d+$') { $index = [int]$choice - 1 }
        if ($index -lt 0 -or $index -ge $catalog.Count) {
            Say 'Ungültige Auswahl.'
        }
        elseif (Start-SupplierContract $Game $catalog[$index].Id) {
            Say ('Auftrag angenommen: ' + $catalog[$index].Name)
            Save-Game $Game
        }
        else { Say 'Noch nicht verfügbar oder bereits Vertrag/Vorteil aktiv.' }
        Pause-Info
    }
}

# Einstieg: Maximal vier Kategorien statt elf Kaufaktionen auf einer Seite.
function Shop-Loop($Game) {
    while ($true) {
        Clear-ScreenSafe
        Show-Section 'SHOP - WAS BRAUCHST DU?'
        Show-QuickTrainSummary $Game.Player
        Say ''
        Show-MenuOption '1' 'Wagen kaufen (landen zunächst im Lager)'
        Show-MenuOption '2' 'Zug verbessern (dauerhafte Upgrades)'
        Show-MenuOption '3' 'Marktlager (Nachfragepreise senken)'
        Show-MenuOption '4' 'Lieferantenverträge (freiwillige Aufträge)'
        Show-MenuOption 'H' 'Was ist Ausrüstung, was ist ein Item?'
        Show-MenuOption '0' 'Zurück zum Depot'
        $choice = Read-Choice '  Shopkategorie'
        switch ($choice) {
            '1' { Shop-CategoryLoop $Game 'Wagen' }
            '2' { Shop-CategoryLoop $Game 'Upgrades' }
            '3' { Shop-MarketMenu $Game }
            '4' { Shop-ContractMenu $Game }
            'H' { Show-GameHelp 'Shop' }
            '0' { return }
            default { Say 'Bitte eine angezeigte Taste eingeben.'; Pause-Info }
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
            Show-Section 'SHOP - WAGEN KAUFEN'
            Say '    Nach dem Kauf: Depot -> Zug verwalten -> Wagen montieren.'
        }
        else {
            Show-Section 'SHOP - ZUG VERBESSERN'
            Say '    Verbesserungen wirken dauerhaft; du musst sie nicht benutzen.'
        }
        Show-QuickTrainSummary $player
        Say ''

        $wagonOptions = @(
            New-DepotOption '1' '2. Klasse' ('CHF ' + $prices.Second) ('Bestand ' + (Get-ShopStock $Game 'Second') + ' | ' + (Get-WagonDefinition 'Second').ShopDescription)
            New-DepotOption '2' '1. Klasse' ('CHF ' + $prices.First) ('Bestand ' + (Get-ShopStock $Game 'First') + ' | ' + (Get-WagonDefinition 'First').ShopDescription)
            New-DepotOption '3' 'Restaurant' ('CHF ' + $prices.Restaurant) ('Bestand ' + (Get-ShopStock $Game 'Restaurant') + ' | ' + (Get-WagonDefinition 'Restaurant').ShopDescription)
        )
        $upgradeOptions = @(
            New-DepotOption '4' 'Doppelstock' ('CHF ' + $prices.Doppelstock) ([string]$script:DepotUpgrades.Doppelstock.ShopDescription)
            New-DepotOption '5' 'Compliance' $(if ($player.InspectorUpgrade -ge $maxCompliance) { 'MAXIMUM' } else { 'CHF ' + $prices.Compliance }) ([string]$script:DepotUpgrades.Compliance.ShopDescription)
            New-DepotOption '6' 'Bahnhof-Joker' $(if ($Game.StationUnlocked) { 'ERWORBEN' } else { 'CHF ' + $prices.BahnhofJoker }) ([string]$script:DepotUpgrades.BahnhofJoker.ShopDescription)
            New-DepotOption '7' 'Zug-Evolution' $(if ($nextEvolution.Available) { 'CHF ' + $prices.ZugEvolution } else { 'MAXIMUM' }) ([string]$nextEvolution.Description)
            New-DepotOption '8' 'Traktionsantrieb' $(if ($player.TraktionLevel -ge $maxTraction) { 'MAXIMUM' } else { 'CHF ' + $prices.Traktion }) ('+5% Angriff je Stufe. Stufe {0}/{1}. Weitere Stufen durch Evolution.' -f $player.TraktionLevel, $maxTraction)
            New-DepotOption '9' 'Energiereserve' $(if ($player.EnergieLevel -ge $maxEnergy) { 'MAXIMUM' } else { 'CHF ' + $prices.Energie }) ('+1 maximale Energie je Stufe. Stufe {0}/{1}.' -f $player.EnergieLevel, $maxEnergy)
        )
        if ($Category -eq 'Wagen') {
            Show-DepotOptions $wagonOptions $wagonOptions
            Say ''
            Show-MenuOption 'D' 'Wagendetails (montierte Wagen)'
        }
        else {
            Show-DepotOptions $upgradeOptions $upgradeOptions
        }
        Say ''
        Show-MenuOption 'H' 'Hilfe zu Kategorien und Wirkungen'
        Show-MenuOption '0' 'Zurück zu Shopkategorien'
        $choice = Read-Choice '  Shop'
        $message = ''
        if ($choice -eq 'H') { Show-GameHelp 'Shop'; continue }
        $allowedChoices = if ($Category -eq 'Wagen') {
            @('1','2','3','D','0')
        }
        else { @('4','5','6','7','8','9','0') }
        if ($choice -notin $allowedChoices) {
            Say 'Bitte eine auf dieser Seite angezeigte Taste wählen.'
            Pause-Info
            continue
        }
        switch ($choice) {
            '1' {
                if ((Get-ShopStock $Game 'Second') -le 0) { $message = '2. Klasse ist ausverkauft.' }
                elseif (Buy-Item $Game $prices.Second) {
                    $player.OwnedWagons = @($player.OwnedWagons) + @(New-Wagon 'Second')
                    Complete-MarketPurchase $Game 'Second'
                    $message = '2.-Klasse-Wagen gekauft und im Bestand abgelegt.'
                }
            }
            '2' {
                if ((Get-ShopStock $Game 'First') -le 0) { $message = '1. Klasse ist ausverkauft.' }
                elseif (Buy-Item $Game $prices.First) {
                    $player.OwnedWagons = @($player.OwnedWagons) + @(New-Wagon 'First')
                    Complete-MarketPurchase $Game 'First'
                    $message = '1.-Klasse-Wagen gekauft und im Bestand abgelegt.'
                }
            }
            '3' {
                if ((Get-ShopStock $Game 'Restaurant') -le 0) { $message = 'Restaurantwagen sind ausverkauft.' }
                elseif (Buy-Item $Game $prices.Restaurant) {
                    $player.OwnedWagons = @($player.OwnedWagons) + @(New-Wagon 'Restaurant')
                    Complete-MarketPurchase $Game 'Restaurant'
                    $message = 'Restaurantwagen gekauft und im Bestand abgelegt.'
                }
            }
            '4' {
                Show-Train $player
                $answer = Read-Choice 'Wagennummer (1./2. Klasse, noch einstöckig)'
                if ($answer -match '^\d+$' -and [int]$answer -ge 1 -and [int]$answer -le @($player.Wagons).Count) {
                    $wagon = $player.Wagons[[int]$answer-1]
                    if ($wagon.Kind -ne 'Restaurant' -and [int]$wagon.Decks -eq 1) {
                        if (Buy-Item $Game $prices.Doppelstock) {
                            $wagon.Decks = 2
                            $wagon.Capacity = [int]$wagon.Capacity * 2
                            Complete-MarketPurchase $Game 'Doppelstock'
                            $message = 'Doppelstock erfolgreich eingebaut.'
                        }
                    }
                    else { $message = 'Dieser Wagen kann nicht weiter aufgestockt werden.' }
                }
                else { $message = 'Ungültige Wagennummer.' }
            }
            '5' {
                if ($player.InspectorUpgrade -ge $maxCompliance) { $message = 'Compliance bereits maximal.' }
                elseif (Buy-Item $Game $prices.Compliance) {
                    $player.InspectorUpgrade = [int]$player.InspectorUpgrade + 1
                    foreach ($wagon in @($player.Wagons) + @($player.OwnedWagons)) {
                        $wagon.InvalidTickets = [int][Math]::Floor($wagon.InvalidTickets * 0.75)
                    }
                    Complete-MarketPurchase $Game 'Compliance'
                    $message = 'Compliance verbessert. Weniger Schwarzfahrer pro Runde.'
                }
            }
            '6' {
                if ($Game.StationUnlocked) { $message = 'Bahnhof-Joker bereits freigeschaltet.' }
                elseif (Buy-Item $Game $prices.BahnhofJoker) {
                    $Game.StationUnlocked = $true
                    Complete-MarketPurchase $Game 'BahnhofJoker'
                    $message = 'Bahnhof-Joker freigeschaltet.'
                }
            }
            '7' {
                if (-not $nextEvolution.Available) { $message = 'Höchste Zugklasse erreicht.' }
                elseif (Buy-Item $Game $prices.ZugEvolution) {
                    $player.Category = $nextEvolution.NextCategory
                    $player.Name = $nextEvolution.NewName
                    $message = $nextEvolution.BuyMessage
                }
            }
            '8' {
                if ($player.TraktionLevel -ge $maxTraction) { $message = 'Traktionsantrieb für diese Zugklasse maximal.' }
                elseif (Buy-Item $Game $prices.Traktion) {
                    $player.TraktionLevel = [int]$player.TraktionLevel + 1
                    Complete-MarketPurchase $Game 'Traktion'
                    $message = 'Traktionsantrieb auf Stufe ' + $player.TraktionLevel + ' verbessert.'
                }
            }
            '9' {
                if ($player.EnergieLevel -ge $maxEnergy) { $message = 'Energiereserve für diese Zugklasse maximal.' }
                elseif (Buy-Item $Game $prices.Energie) {
                    $player.EnergieLevel = [int]$player.EnergieLevel + 1
                    $player.MaxEnergy = [int]$player.MaxEnergy + 1
                    $player.Energy = [int]$player.Energy + 1
                    Complete-MarketPurchase $Game 'Energie'
                    $message = 'Energiereserve auf Stufe ' + $player.EnergieLevel + ' verbessert.'
                }
            }
            'M' { Shop-MarketMenu $Game; continue }
            'K' { Shop-ContractMenu $Game; continue }
            'D' {
                Clear-ScreenSafe
                Show-Section 'WAGENDETAILS'
                Show-WagonGrid $player
                $number = 1
                foreach ($wagon in @($player.Wagons)) {
                    Show-InlineFields -Fields @(('Wagen {0}: {1}' -f $number, (Wagon-EffectText $wagon)))
                    $number++
                }
                Pause-Info
                continue
            }
            '0' { Save-Game $Game; return }
            default { $message = 'Ungültige Eingabe.' }
        }
        if ($message) {
            Say $message
            Add-GameLog $Game $message
        }
        Save-Game $Game
        Pause-Info 'Zurück zum Shop: ENTER'
    }
}
