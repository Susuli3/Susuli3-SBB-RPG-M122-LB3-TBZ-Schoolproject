#requires -Version 7.6
<#
Regressionstests v0.10: Markt, Verträge, Fähigkeitskosten, Schwarzfahrer,
Kontrolleur pro Fahrtabschnitt und unveränderte JSON-Save-Kompatibilität.
Keine Internetverbindung und keine interaktive Eingabe notwendig.
#>
function Run-EconomyAndAbilitiesTests {
    Show-Subsection 'REGRESSIONSTESTS V0.10 - WIRTSCHAFT UND FÄHIGKEITEN'
    $previousSave = Get-SaveFile
    $testDirectory = Join-Path ([System.IO.Path]::GetTempPath()) (
        'SBB-JRPG-Wirtschaft-' + [guid]::NewGuid().ToString('N')
    )
    New-Item -ItemType Directory -Path $testDirectory -Force | Out-Null

    try {
        Set-SaveFile (Join-Path $testDirectory 'wirtschaft.json')
        $game = New-Game (Get-OfflineRoute)
        Assert-True (
            ((Get-ShopPrice $game 'Second' 45) -eq 45) -and
            ((Get-ShopPrice $game 'Compliance' 35 0) -eq 35) -and
            ((Get-ShopPrice $game 'Compliance' 35 1) -eq 46)
        ) 'Markt: Erstpreis bleibt fix, weitere Upgrade-Stufen steigen prozentual'

        $firstStock = Get-ShopStock $game 'Second'
        Complete-MarketPurchase $game 'Second'
        Assert-True (
            ((Get-ShopStock $game 'Second') -eq ($firstStock - 1)) -and
            ((Get-ShopPrice $game 'Second' 45) -gt 45)
        ) 'Markt: Einkauf reduziert Warenbestand und erhöht Nachfragepreis'

        $game.Player.OwnedWagons = @((New-Wagon 'Second'))
        $beforeMoney = [int]$game.Player.Money
        $resale = Complete-WagonResale $game 0 45 65
        Assert-True (
            ($resale -eq 22) -and
            (([int]$game.Player.Money - [int]$beforeMoney) -eq 22) -and
            (@($game.Player.OwnedWagons).Count -eq 0) -and
            ((Get-ShopStock $game 'Second') -eq $firstStock)
        ) 'Builder: Rückkauf entfernt Lagerwagen und erstattet 50% des Basispreises'

        # Eine 20%-Geldgrenze statt CHF-Maximalwert und nur Busse je Auswurf.
        Assert-True (
            ((Get-InspectionFine 6 20) -eq 4) -and
            ((Get-InspectionFine 3 100) -eq 12) -and
            ((Get-InspectionFine 0 100) -eq 0)
        ) 'Billetbusse: fixer Betrag pro Auswurf, prozentual am Guthaben begrenzt'

        $player = New-Train 'VIP-Test' 'S' @(
            (New-Wagon 'First' 1 20), (New-Wagon 'Second' 1 12)
        ) $true
        $enemy = New-Train 'Chaos-Ziel' 'S' @(
            (New-Wagon 'First' 1 12), (New-Wagon 'Second' 1 20)
        ) $true
        $beforeFirst = [int]$player.Wagons[0].Passengers
        $beforeSecond = [int]$player.Wagons[1].Passengers
        $vip = Invoke-WagonAbility $player $enemy 'V'
        Assert-True (
            $vip.Success -and $vip.ConsumesTurn -and
            ([int]$player.Wagons[0].Passengers -eq ($beforeFirst - 4)) -and
            ([int]$player.Wagons[1].Passengers -eq ($beforeSecond + 4)) -and
            ([int]$player.VIPBoostAttacks -eq 2)
        ) 'VIP: 20% der 1.-Klasse-Passagiere wechseln und 2 Angriffe werden verstärkt'
        $chaos = Invoke-WagonAbility $player $enemy 'S'
        Assert-True (
            $chaos.Success -and $chaos.ConsumesTurn -and
            ([int]$player.Wagons[1].PersistentInvalidTickets -eq 3) -and
            ([int]$enemy.FirstClassDisruptionAttacks -eq 2)
        ) 'Klassenchaos: 15% ungültige Billette und 2 gegnerische Angriffsmali'
        Shuffle-InvalidTickets $player 0
        Assert-True (
            ([int]$player.Wagons[1].InvalidTickets -eq 3) -and
            ([int]$player.Wagons[1].PersistentInvalidTickets -eq 3)
        ) 'Schwarzfahrer: Dauerhafte Fähigkeits-Folgen überleben den Zufalls-Reroll'
        $currentPassengerCount = (Get-Stats $player).Passengers
        $attackBeforeEjection = (Get-Stats $player).Attack
        [void](Eject-Passengers $player 2)
        Assert-True (
            ((Get-Stats $player).Passengers -eq $currentPassengerCount - 2) -and
            ((Get-Stats $player).Attack -lt $attackBeforeEjection)
        ) 'Billetkontrolle: Auswurf senkt dauerhaft Personen und Angriff'

        $inspectorGame = New-Game (Get-OfflineRoute)
        $inspectorGame.Battle = [pscustomobject]@{
            Enemy = (New-Enemy $inspectorGame)
            Turn = 1
            Journey = $null
        }
        $firstInspection = Invoke-TicketInspection $inspectorGame.Player $inspectorGame.Battle.Enemy $inspectorGame
        $secondInspectionReason = Get-TicketInspectionBlockReason $inspectorGame $inspectorGame.Player
        Assert-True (
            ($firstInspection -is [string]) -and
            ($secondInspectionReason -like '*bereits eingesetzt*')
        ) 'Kontrolleur: Auf einem Fahrtabschnitt nur eine Kontrolle erlaubt'
        $inspectorGame.StageIndex = 1
        Assert-True (-not (Get-TicketInspectionBlockReason $inspectorGame $inspectorGame.Player)) 'Kontrolleur: Neuer Streckenabschnitt gibt neuen Einsatz frei'

        # Seltene Marktbeute mit garantiertem 8. Sieg bei fortlaufender Pechserie.
        $lootGame = New-Game (Get-OfflineRoute)
        for ($miss = 0; $miss -lt 7; $miss++) {
            [void](Roll-MarketLoot $lootGame 100 50)
        }
        $guaranteedLoot = Roll-MarketLoot $lootGame 100 50
        Assert-True (
            ($guaranteedLoot -eq 'Nachschublieferung') -and
            ($lootGame.Economy.CoolingSingle -eq 1) -and
            ($lootGame.Economy.LootMisses -eq 0)
        ) 'Marktbeute: Spätestens der achte Sieg bringt eine Lieferung'
        $lootGame.Economy.Demand.First = 5
        $cooled = Use-MarketCooling $lootGame 'Einzel' 'First'
        Assert-True ($cooled -and ($lootGame.Economy.Demand.First -eq 2)) 'Marktbeute: Gezielter Nachschub reduziert nur Nachfrage'

        $contractGame = New-Game (Get-OfflineRoute)
        Assert-True (Start-SupplierContract $contractGame 'Ersatzteile') 'Liefervertrag: Ein Auftrag kann angenommen werden'
        $progress = New-PerformanceRecord $contractGame (New-Enemy $contractGame)
        $firstContractWin = Update-SupplierContract $contractGame $true $progress
        $secondContractWin = Update-SupplierContract $contractGame $true $progress
        Assert-True (
            ($firstContractWin -like '*1/2*') -and
            ($secondContractWin -like '*freigeschaltet*') -and
            ($null -ne $contractGame.Economy.ActiveBenefit) -and
            ($contractGame.Economy.ActiveBenefit.RemainingPurchases -eq 3)
        ) 'Liefervertrag: Ziel führt zu 3 begrenzten Rabatt-Käufen'

        Assert-True (
            (-not (Select-GameRegion $game 'Alpenraum')) -and
            (-not (Get-BossUnlocked $game))
        ) 'Regionen und Bosszüge sind an Progression gebunden'

        Save-Game $lootGame
        $loadedGame = Load-Game
        Assert-True (
            ($loadedGame.Economy.Demand.First -eq 2) -and
            ($loadedGame.Economy.LootMisses -eq 0) -and
            ($loadedGame.Player.Wagons.Count -eq $lootGame.Player.Wagons.Count)
        ) 'Saves: Nachfrage, Beute und Wagen werden unverändert gesichert'
    }
    finally {
        Set-SaveFile $previousSave
        if (Test-Path -LiteralPath $testDirectory) {
            Remove-Item -LiteralPath $testDirectory -Recurse -Force
        }
    }
}
