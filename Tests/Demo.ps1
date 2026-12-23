#requires -Version 7.6
# Deterministische Offline-Demonstration der Spielmechaniken.

function Run-Demo {
    Show-Section "SBB JRPG $(Get-JrpgVersion) - SPIELREGEL-DEMO (OFFLINE)"
    Write-GameMessage '    Keine Spielereingaben, keine Internetverbindung.'
    Write-GameMessage '    Das Demo prüft neue Wirtschaft und Wagenfähigkeiten, keine echten UI-Klicks.'
    $game = New-Game (Get-OfflineRoute)

    Show-Subsection '1/8: Spielerzug und Grundwerte'
    Show-QuickTrainSummary $game.Player
    $attackBefore = (Get-Stats $game.Player).Attack
    [void](Add-TrainDamage $game.Player 10)
    Assert-Demo ((Get-Stats $game.Player).Attack -eq $attackBefore) `
        '10 HP Schaden verändern den Angriff nicht'

    Show-Subsection '2/8: Einkaufen und Warenbestand'
    $basePrice = Get-ShopPrice $game 'Second' (Get-WagonDefinition 'Second').Price
    $stockBefore = Get-ShopStock $game 'Second'
    Complete-MarketPurchase $game 'Second'
    $currentPrice = Get-ShopPrice $game 'Second' (Get-WagonDefinition 'Second').Price
    Write-GameMessage ('    2. Klasse: CHF {0} -> CHF {1}' -f $basePrice, $currentPrice)
    Write-GameMessage ('    Warenbestand: {0} -> {1}' -f $stockBefore, (Get-ShopStock $game 'Second'))
    Assert-Demo (($currentPrice -gt $basePrice) -and
        ((Get-ShopStock $game 'Second') -eq ($stockBefore - 1))) `
        'Kauf erhöht Nachfragepreis und reduziert Lieferbestand'

    Show-Subsection '3/8: Wagenfähigkeit statt gekaufter Personen-Items'
    $actor = New-Train 'Fähigkeitstest' 'S' @(
        (New-Wagon 'First' 1 20), (New-Wagon 'Second' 1 12)
    ) $true
    $opponent = New-Train 'Gegner' 'S' @(
        (New-Wagon 'First' 1 12), (New-Wagon 'Second' 1 20)
    ) $true
    $vipResult = Invoke-WagonAbility $actor $opponent 'V'
    Write-GameMessage ('    ' + $vipResult.Message)
    Assert-Demo ($vipResult.Success -and $actor.VIPAbilityCooldown -eq 4 -and
        $actor.VIPBoostAttacks -eq 3) 'VIP: 20% Transfer, 3 verstärkte Angriffe, Cooldown'
    $chaosResult = Invoke-WagonAbility $actor $opponent 'S'
    Write-GameMessage ('    ' + $chaosResult.Message)
    Assert-Demo ($chaosResult.Success -and $opponent.FirstClassDisruptionAttacks -eq 3) `
        'Klassenchaos: ungültige Tickets und gegnerischer Malus'

    Show-Subsection '4/8: Marktbeute und Nachfrage senken'
    $game.Economy.Demand.First = 5
    for ($lootRollIndex = 0; $lootRollIndex -lt 7; $lootRollIndex++) { [void](Roll-MarketLoot $game 100 50) }
    $loot = Roll-MarketLoot $game 100 50
    $used = Use-MarketCooling $game 'Einzel' 'First'
    Assert-Demo (($loot -eq 'Nachschublieferung') -and $used -and
        ($game.Economy.Demand.First -eq 2)) `
        'Garantierte 8. Beute reduziert Erstklasse-Nachfrage 5 -> 2'

    Show-Subsection '5/8: Lieferantenvertrag'
    $contractGame = New-Game (Get-OfflineRoute)
    $accepted = Start-SupplierContract $contractGame 'Ersatzteile'
    $performance = New-PerformanceRecord $contractGame (New-Enemy $contractGame)
    $firstResult = Update-SupplierContract $contractGame $true $performance
    $secondResult = Update-SupplierContract $contractGame $true $performance
    Write-GameMessage ('    ' + $firstResult)
    Write-GameMessage ('    ' + $secondResult)
    Assert-Demo ($accepted -and $contractGame.Economy.ActiveBenefit.RemainingPurchases -eq 3) `
        '2 qualifizierte Siege erzeugen 3 Rabattkäufe'

    Show-Subsection '6/8: Regionalboss und Freischaltung'
    Assert-Demo (-not (Get-BossUnlocked $game)) 'Boss am Start noch gesperrt'
    $game.Level = 2
    $game.Wins = 3
    Assert-Demo (Get-BossUnlocked $game) 'Boss ab Stufe 2 und 3 Siegen herausforderbar'

    Show-Subsection '7/8: Speichern und Laden'
    $game.TutorialSeen = $true
    Save-Game $game
    $loaded = Load-Game
    Assert-Demo (($null -ne $loaded) -and $loaded.TutorialSeen -and
        ($loaded.Economy.Demand.First -eq 2) -and $loaded.Level -eq 2 -and
        ($loaded.Wins -eq 3)) 'Save sichert Wirtschaft, Progression und Tutorialstatus'
    Write-GameMessage ''
    Show-Subsection '8/8: Spielhandbuch und zentrale Texte'
    $chapters = @(Get-GameGuideChapters)
    $anzeige = Get-Module Anzeige | Select-Object -First 1
    $guide = & $anzeige {
        $root = Get-GameGuideNode 'Bibliothek'
        foreach ($id in $root.Kinder) {
            (Get-GameGuideNode ('Bibliothek/' + $id)).Titel
        }
    }
    foreach ($title in $guide) { Write-GameMessage ('    ' + $title) }
    Assert-Demo ($guide.Count -eq 3 -and $chapters.Count -ge 11) 'Spielhandbuch mit drei Büchern ist ohne Benutzereingaben abrufbar'
    $navigationOk = & $anzeige {
        $path = Get-GameGuideStartPath 'Kampf'
        ((Get-GameGuideNextPath $path '0') -eq 'Bibliothek/Kampfbuch') -and
        ((Get-GameGuideNextPath $path 'Q') -eq '')
    }
    Assert-Demo $navigationOk 'Kontextnavigation: zurück zum Buch oder direkt schliessen'
    $handbookDirectory = Join-Path $script:TestProjectRoot 'Handbuch'
    Assert-Demo ((Test-Path -LiteralPath (Join-Path $handbookDirectory 'Struktur.json')) -and
        (Test-Path -LiteralPath (Join-Path $handbookDirectory 'Bibliothek.md'))) `
        'Handbuchstruktur und Markdown-Kapitel liegen getrennt vor' 
    Assert-Demo ((Get-WagonDefinition 'Second').Name -eq (Get-GameText 'DatenWagentypen.SecondName')) 'Wagentext stammt aus der Sprachdatei'
    Write-GameMessage ''
    Write-GameMessage ('Demo-Spielstand: ' + (Get-SaveFile))
    $depotModule = Get-Module Depot | Select-Object -First 1
    $catalogueValid = & $depotModule {
        @($script:TutorialDefinition.Schritte).Count -eq 3 -and
            $script:ShopDefinition.Kategorien.Count -eq 4 -and
            $script:ShopDefinition.Wagen.Count -eq 3
    }
    Assert-Demo $catalogueValid 'Tutorial und Shop-Katalog sind als Daten geladen'
    Write-GameMessage 'Demo bestanden. Native UI-/Klickabläufe werden durch -Demo nicht getestet.'
}
