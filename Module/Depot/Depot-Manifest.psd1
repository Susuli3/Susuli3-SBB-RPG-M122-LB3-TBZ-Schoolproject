@{
    # MANIFEST: Metadaten, Versionsangaben und oeffentliche Exporte.
    RootModule        = 'Depot.psm1'
    ModuleVersion     = '1.0.0'
    GUID              = '2331f8d6-a99d-5f58-a10f-154b99c3587f'
    Author            = 'SBB-JRPG Team'
    Description       = 'Shop, Upgrades, Zugservice und Recovery.'
    PowerShellVersion = '5.1'

    # Oeffentliche Funktionen sind explizit aufgelistet.
    # Bei neuen Exporten auch die Liste in der .psm1 aktualisieren.
    FunctionsToExport = @(
        'Buy-Item'
        'Repair-TrainAtDepot'
        'Depot-Loop'
    )
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()

    # Interne .ps1-Dateien werden weiterhin von der .psm1 geladen.
    FileList = @(
        'Daten\Upgrades.psd1'
        'Depot-Manifest.psd1'
        'Depot.psm1'
        'DepotMenue.ps1'
        'DepotService.ps1'
    )
}
