#requires -Version 5.1
<#
V0.11: Automatische, nicht-interaktive Kontrollen zu Benutzerfreundlichkeit.
Komplette Menünavigation muss ergänzend manuell in Windows getestet werden.
#>
function Run-UsabilityTests {
    Show-Subsection 'REGRESSIONSTESTS V0.11 - ONBOARDING UND ANZEIGE'
    $fullBar = Format-HealthBar 'HP' 100 100
    $emptyBar = Format-HealthBar 'HP' 0 100
    $halfBar = Format-HealthBar 'HP' 50 100
    Assert-True (($fullBar -eq ('    HP [' + ('#' * 18) + '] 100/100')) -and
        ($emptyBar -eq ('    HP [' + ('-' * 18) + '] 0/100')) -and
        ($halfBar -eq ('    HP [' + ('#' * 9) + ('-' * 9) + '] 50/100'))) `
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

    $fresh = New-Game (Offline-Route)
    Assert-True (-not $fresh.TutorialSeen) 'Tutorial: Neues Spiel startet ohne Einführungsabschluss'
    $fresh.TutorialSeen = $true
    [void](Update-SaveSchema $fresh)
    Assert-True $fresh.TutorialSeen 'Tutorial: Abgeschlossener Status bleibt erhalten'

    $old = New-Game (Offline-Route)
    $old.PSObject.Properties.Remove('TutorialSeen')
    [void](Update-SaveSchema $old)
    Assert-True $old.TutorialSeen 'Tutorial: Alte Saves erhalten keinen erzwungenen Erststart'

    # Reale Backendpreise statt Duplikate in der Benutzeroberfläche.
    $game = New-Game (Offline-Route)
    $second = Get-ShopPrice $game 'Second' 45
    Complete-MarketPurchase $game 'Second'
    $afterPurchase = Get-ShopPrice $game 'Second' 45
    Assert-True (($second -eq 45) -and ($afterPurchase -gt $second)) `
        'Shop: Bestehende Wirtschafts-Preisberechnung bleibt intakt'
}
