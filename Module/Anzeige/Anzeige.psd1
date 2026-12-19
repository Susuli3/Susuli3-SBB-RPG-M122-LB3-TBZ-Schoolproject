@{
    # MANIFEST: Metadaten, Versionsangaben und oeffentliche Exporte.
    RootModule        = 'Anzeige.psm1'
    ModuleVersion     = '0.13.1'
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
        'Konsole.ps1'
        'Raster.ps1'
        'Meldungen.ps1'
        'Zuganzeigen.ps1'
        'Sprache/de-CH.json'
        'Sprache/de-CH.schema.json'
    )
}
