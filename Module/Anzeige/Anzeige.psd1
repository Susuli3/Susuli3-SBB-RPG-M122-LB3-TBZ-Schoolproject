@{
    # MANIFEST: Metadaten, Versionsangaben und oeffentliche Exporte.
    RootModule        = 'Anzeige.psm1'
    ModuleVersion     = '1.0.0'
    GUID              = '13bfec30-79bf-5152-9578-059e35918969'
    Author            = 'SBB-JRPG Team'
    Description       = 'Konsolenausgabe, Zugansichten und getrennte Kampfmeldungen.'
    PowerShellVersion = '5.1'

    # Oeffentliche Funktionen sind explizit aufgelistet.
    # Bei neuen Exporten auch die Liste in der .psm1 aktualisieren.
    FunctionsToExport = @(
        'Say'
        'Clear-ScreenSafe'
        'Show-Section'
        'Show-Subsection'
        'Show-MenuOption'
        'Format-InlineFields'
        'Format-AlignedRows'
        'Show-InlineFields'
        'Format-MenuOptions'
        'Show-MenuOptions'
        'Pause-Info'
        'Read-Choice'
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
    )
}
