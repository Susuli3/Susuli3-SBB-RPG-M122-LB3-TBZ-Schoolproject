@{
    # MANIFEST: Metadaten, Versionsangaben und oeffentliche Exporte.
    RootModule        = 'Strecke.psm1'
    ModuleVersion     = '0.25.0'
    GUID              = '216db411-b469-516a-b996-77919e8e51e7'
    Author            = 'SBB-JRPG Team'
    Description       = 'Schweizer Weltkarte, Streckenplanung, Fahrplan-API, Offline-Fallback und Gegnerformationen.'
    PowerShellVersion = '7.6'
    CompatiblePSEditions = @('Core')

    # Oeffentliche Funktionen sind explizit aufgelistet.
    # Einzige öffentliche Exportliste: die .psm1 wiederholt sie nicht.
    FunctionsToExport = @(
        'Import-JrpgTimetable'
        'Get-WorldMapNetwork'
        'Get-WorldMapPlans'
        'New-WorldMapJourney'
        'New-Stage'
        'New-JourneyStop'
        'Get-StopTurnInterval'
        'Get-RouteDuration'
        'New-JourneyRoute'
        'New-OfflineJourneyRoute'
        'Convert-ConnectionToJourneyRoute'
        'Convert-FormationResponseToTypes'
        'Get-OfflineRoute'
        'Set-RouteEndpoints'
        'Get-Route'
        'Get-TimetableJourney'
        'Get-FormationTypes'
        'New-Enemy'
    )
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @(
        'Offline-Route'
    )

    # Interne .ps1-Dateien werden weiterhin von der .psm1 geladen.
    FileList = @(
        'RailML.ps1'
        'Daten/Gegnerformationen.json'
        'Daten/Gegnerformationen.schema.json'
        'Daten/OfflineStrecken.json'
        'Daten/OfflineStrecken.schema.json'
        'Daten/Import/Bahnpost.railml'
        'Daten/Schweiz.xml'
        'Daten/Schweiz.xsd'
        'Weltkarte.ps1'
        'FahrplanAPI.ps1'
        'Halteplan.ps1'
        'OfflineStrecken.ps1'
        'Strecke.psd1'
        'Strecke.psm1'
        'Streckenmodelle.ps1'
        'Zugformationen.ps1'
    )
}
