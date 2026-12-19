#requires -Version 7.6
# Spieloptionen und Streckenquellen umschalten.

function Show-Settings {
    while ($true) {
        Clear-ScreenSafe
        Show-Section (Get-GameText 'Hauptmenue.Einstellungen')
        $routeMode = if ($script:OfflineMode) { (Get-GameText 'Hauptmenue.OfflineErzwingen') } else { (Get-GameText 'Hauptmenue.ApiZuerstOfflineFallback') }
        Write-GameMessage ((Get-GameText 'Hauptmenue.Streckenquelle') + $routeMode)
        Write-GameMessage (Get-GameText 'Hauptmenue.DarstellungNativeKonsoleWpfNochNichtEingebaut')
        Write-GameMessage ''
        Show-MenuOption '1' (Get-GameText 'Hauptmenue.StreckenquelleUmschaltenGiltFurNeuGeladeneRouten')
        $animationStatus = if ($env:SBB_JRPG_ANIMATIONS -eq '0') { (Get-GameText 'Hauptmenue.AnimationAus') } elseif (Test-ConsoleAnimation) { (Get-GameText 'Hauptmenue.EinFallsKonsoleGeeignet') } else { (Get-GameText 'Hauptmenue.AnimationHostNichtGeeignet') }
        Show-MenuOption '2' ((Get-GameText 'Hauptmenue.KurzeAnimationen') + $animationStatus)
        $colorStatus = if ($env:SBB_JRPG_NO_COLOR -eq '1' -or $env:NO_COLOR) { Get-GameText 'Visual.FarbeAus' }
        elseif (Test-CuiAnsiSupport) { Get-GameText 'Visual.FarbeEin' }
        else { Get-GameText 'Visual.FarbeHost' }
        Show-MenuOption '3' ((Get-GameText 'Visual.Farbmodus') -f $colorStatus)
        Show-MenuOption 'H' (Get-GameText 'Hauptmenue.Hilfe')
        Show-MenuOption '0' (Get-GameText 'Hauptmenue.ZuruckZumHauptmenu')
        $choice = Read-Choice (Get-GameText 'Hauptmenue.Einstellungen2')
        switch ($choice) {
            '1' { $script:OfflineMode = -not $script:OfflineMode }
            '2' {
                if ($env:SBB_JRPG_ANIMATIONS -eq '0') { $env:SBB_JRPG_ANIMATIONS = '1' }
                else { $env:SBB_JRPG_ANIMATIONS = '0' }
            }
            '3' {
                if ($env:SBB_JRPG_NO_COLOR -eq '1') { $env:SBB_JRPG_NO_COLOR = '0' }
                else { $env:SBB_JRPG_NO_COLOR = '1' }
            }
            'H' { Show-GameHelp 'Settings' }
            '0' { return }
            default { Write-GameMessage (Get-GameText 'Hauptmenue.UngultigeEingabe'); Wait-GameConfirmation }
        }
    }
}
