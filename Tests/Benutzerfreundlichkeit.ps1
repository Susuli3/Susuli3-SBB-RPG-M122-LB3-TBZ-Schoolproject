#requires -Version 7.6
<#
V0.11: Automatische, nicht-interaktive Kontrollen zu Benutzerfreundlichkeit.
Komplette Menünavigation muss ergänzend manuell in Windows getestet werden.
#>
function Run-UsabilityTests {
    Show-Subsection 'REGRESSIONSTESTS V0.11 - ONBOARDING UND ANZEIGE'
    $fullBar = Format-HealthBar 'HP' 100 100
    $emptyBar = Format-HealthBar 'HP' 0 100
    $halfBar = Format-HealthBar 'HP' 50 100
    Assert-True (($fullBar -eq ('    HP [' + ('█' * 18) + '] 100/100')) -and
        ($emptyBar -eq ('    HP [' + ('░' * 18) + '] 0/100')) -and
        ($halfBar -eq ('    HP [' + ('█' * 9) + ('░' * 9) + '] 50/100'))) `
        'CUI: HP-Balken bei 0, 50, 100% konsistent'

    # Pure Formatierung ohne Console.SetCursorPosition; teste die Schleife auch
    # in CI/umgeleiteten Ausgaben, in denen Animationen abgeschaltet sind.
    $animationSetting = $env:SBB_JRPG_ANIMATIONS
    try {
        $env:SBB_JRPG_ANIMATIONS = '0'
        Assert-True (-not (Test-ConsoleAnimation)) 'CUI: Animation lässt sich sicher deaktivieren'
        Show-ConsolePulse 'Test'
    }
    finally { $env:SBB_JRPG_ANIMATIONS = $animationSetting }

    $fresh = New-Game (Get-OfflineRoute)
    Assert-True (-not $fresh.TutorialSeen) 'Tutorial: Neues Spiel startet ohne Einführungsabschluss'
    $fresh.TutorialSeen = $true
    [void](Update-SaveSchema $fresh)
    Assert-True $fresh.TutorialSeen 'Tutorial: Abgeschlossener Status bleibt erhalten'

    $old = New-Game (Get-OfflineRoute)
    $old.PSObject.Properties.Remove('TutorialSeen')
    [void](Update-SaveSchema $old)
    Assert-True $old.TutorialSeen 'Tutorial: Alte Saves erhalten keinen erzwungenen Erststart'

    # Breite und schmale Layouts; keine Inhalte verschwinden.
    foreach ($screenWidth in @(40, 80, 120, 180)) {
        $columns = @(Format-CuiColumns -Left @('Spieler', 'HP 100/100') -Right @('Gegner', 'HP 80/100') -MaxWidth $screenWidth)
        Assert-True ((@($columns | Where-Object { $_.Length -gt $screenWidth }).Count -eq 0) -and (($columns -join ' ') -match 'Spieler') -and (($columns -join ' ') -match 'Gegner')) ('CUI: Spalten bei Breite ' + $screenWidth)
        $trainArt = @(Format-TrainArt -Train $fresh.Player -MaxWidth $screenWidth)
        $compactArt = @(Format-TrainArt -Train $fresh.Player -MaxWidth $screenWidth -Compact)
        Assert-True ((@($compactArt | Where-Object { $_.Length -gt $screenWidth }).Count -eq 0) -and (($compactArt -join ' ') -match 'LOK')) ('CUI: kompakte Zugzeichnung bei Breite ' + $screenWidth)
        Assert-True (($trainArt.Count -ge 3) -and (@($trainArt | Where-Object { $_.Length -gt $screenWidth }).Count -eq 0)) ('CUI: Zugzeichnung bei Breite ' + $screenWidth)
    }
    $wideColumns = @(Format-CuiColumns -Left @('Spieler') -Right @('Gegner') -MaxWidth 120)
    Assert-True ($wideColumns.Count -eq 1) 'CUI: Breiter Bildschirm nutzt beide Seiten'

    # Reale Backendpreise statt Duplikate in der Benutzeroberfläche.
    $game = New-Game (Get-OfflineRoute)
    $second = Get-ShopPrice $game 'Second' 45
    Complete-MarketPurchase $game 'Second'
    $afterPurchase = Get-ShopPrice $game 'Second' 45
    Assert-True (($second -eq 45) -and ($afterPurchase -gt $second)) `
        'Shop: Bestehende Wirtschafts-Preisberechnung bleibt intakt'
}
