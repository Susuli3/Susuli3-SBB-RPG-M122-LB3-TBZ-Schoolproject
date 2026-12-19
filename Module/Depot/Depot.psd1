@{
    # MANIFEST: Metadaten, Versionsangaben und oeffentliche Exporte.
    RootModule        = 'Depot.psm1'
    ModuleVersion     = '0.13.0'
    GUID              = '2331f8d6-a99d-5f58-a10f-154b99c3587f'
    Author            = 'SBB-JRPG Team'
    Description       = 'Shop, Upgrades, Zugservice und Recovery.'
    PowerShellVersion = '7.6'
    CompatiblePSEditions = @('Core')

    # Oeffentliche Funktionen sind explizit aufgelistet.
    # Einzige öffentliche Exportliste: die .psm1 wiederholt sie nicht.
    FunctionsToExport = @(
        'Buy-Item'
        'Repair-TrainAtDepot'
        'Repair-WagonsAtDepot'
        'Refill-PassengersAtDepot'
        'Refill-EnergyAtDepot'
        'Depot-Loop'
        'Shop-Loop'
        'Builder-Loop'
        'Service-Loop'
    )
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()

    # Interne .ps1-Dateien werden weiterhin von der .psm1 geladen.
    FileList = @(
        'Daten\Upgrades.psd1'
        'Depot.psd1'
        'Depot.psm1'
        'DepotMenue.ps1'
        'DepotHub.ps1'
        'DepotService.ps1'
    )
}
