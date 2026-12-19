@{
    # MANIFEST: Metadaten, Versionsangaben und oeffentliche Exporte.
    RootModule        = 'Strecke.psm1'
    ModuleVersion     = '0.13.0'
    GUID              = '216db411-b469-516a-b996-77919e8e51e7'
    Author            = 'SBB-JRPG Team'
    Description       = 'Schweizer Fahrplan-API, Offline-Fallback und Gegnerformationen.'
    PowerShellVersion = '7.6'
    CompatiblePSEditions = @('Core')

    # Oeffentliche Funktionen sind explizit aufgelistet.
    # Einzige öffentliche Exportliste: die .psm1 wiederholt sie nicht.
    FunctionsToExport = @(
        'New-Stage'
        'New-JourneyStop'
        'Get-StopTurnInterval'
        'New-JourneyRoute'
        'New-OfflineJourneyRoute'
        'Convert-ConnectionToJourneyRoute'
        'Convert-FormationResponseToTypes'
        'Offline-Route'
        'Set-RouteEndpoints'
        'Get-Route'
        'Get-FormationTypes'
        'New-Enemy'
    )
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()

    # Interne .ps1-Dateien werden weiterhin von der .psm1 geladen.
    FileList = @(
        'Daten\OfflineStrecken.psd1'
        'Daten\Gegnerformationen.psd1'
        'Strecke.psd1'
        'Strecke.psm1'
        'FahrplanAPI.ps1'
        'OfflineStrecken.ps1'
        'Streckenmodelle.ps1'
        'Halteplan.ps1'
        'Zugformationen.ps1'
    )
}
