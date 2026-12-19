@{
    # MANIFEST: Metadaten, Versionsangaben und oeffentliche Exporte.
    RootModule        = 'Anzeige.psm1'
    ModuleVersion     = '0.16.0'
    GUID              = '13bfec30-79bf-5152-9578-059e35918969'
    Author            = 'SBB-JRPG Team'
    Description       = 'Konsolenausgabe, Zugansichten und getrennte Kampfmeldungen.'
    PowerShellVersion = '7.6'
    CompatiblePSEditions = @('Core')

    # Oeffentliche Funktionen sind explizit aufgelistet.
    # Einzige öffentliche Exportliste: die .psm1 wiederholt sie nicht.
    FunctionsToExport = @(
        'Say'
        'Clear-ScreenSafe'
        'Show-Section'
        'Show-Subsection'
        'Show-MenuOption'
        'Format-SimpleMenuOption'
        'Format-InlineFields'
        'Show-InlineFields'
        'Format-MenuOptions'
        'Format-WagonRows'
        'Show-MenuOptions'
        'Pause-Info'
        'Read-Choice'
        'Format-HealthBar'
        'Show-HealthBar'
        'Test-ConsoleAnimation'
        'Show-ConsolePulse'
        'Show-HealthTransition'
        'Show-TrainActionAnimation'
        'Format-CuiColumns'
        'Show-MenuGrid'
        'Format-TrainArt'
        'Show-TrainArt'
        'Get-DisplayWidth'
        'Show-GameHelp'
        'Get-GameText'
        'Get-GameGuideChapters'
        'Show-QuickTrainSummary'
        'Add-GameLog'
        'Add-EnemyLog'
        'Show-BattleLogs'
        'Show-RecentLog'
        'Wagon-Label'
        'Wagon-EffectText'
        'Person-ItemDescription'
        'Show-BattleSummary'
        'Show-DepotTrainSummary'
        'Show-WagonGrid'
        'Show-Train'
        'Show-Stage'
        'Show-JourneyStopList'
        'Get-RouteSourceLabel'
    )
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()

    # Interne .ps1-Dateien werden weiterhin von der .psm1 geladen.
    FileList = @(
        'Anzeige.psd1'
        'Anzeige.psm1'
        'Handbuch/Handbuch.ps1'
        'Handbuch/HandbuchDaten.ps1'
        'Handbuch/HandbuchNavigation.ps1'
        'Konsole.ps1'
        'Konsole/Animationen.ps1'
        'Konsole/BildschirmLayout.ps1'
        'Konsole/ZugArt.ps1'
        'Konsole/Gesundheitsanzeige.ps1'
        'Konsole/TerminalStil.ps1'
        'Konsole/MarkdownAnzeige.ps1'
        'Meldungen.ps1'
        'Raster.ps1'
        'Streckenanzeigen.ps1'
        'WagenRaster.ps1'
        'Zuganzeigen.ps1'
    )
}
