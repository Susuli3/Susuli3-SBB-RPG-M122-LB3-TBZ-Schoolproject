@{
    # MANIFEST: Metadaten, Versionsangaben und oeffentliche Exporte.
    RootModule        = 'Depot.psm1'
    ModuleVersion     = '0.20.2.1'
    GUID              = '2331f8d6-a99d-5f58-a10f-154b99c3587f'
    Author            = 'SBB-JRPG Team'
    Description       = 'Shop, Upgrades, Zugservice und Recovery.'
    PowerShellVersion = '7.6'
    CompatiblePSEditions = @('Core')

    # Oeffentliche Funktionen sind explizit aufgelistet.
    # Einzige öffentliche Exportliste: die .psm1 wiederholt sie nicht.
    FunctionsToExport = @(
        'Buy-Item'
        'Invoke-ShopPurchase'
        'Repair-TrainAtDepot'
        'Repair-WagonsAtDepot'
        'Refill-PassengersAtDepot'
        'Start-DepotLoop'
        'Start-ShopLoop'
        'Start-BuilderLoop'
        'Start-ServiceLoop'
    )
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @(
        'Shop-Loop'
        'Depot-Loop'
        'Service-Loop'
        'Builder-Loop'
    )

    # Interne .ps1-Dateien werden weiterhin von der .psm1 geladen.
    FileList = @(
        'Ansichten/EinstiegsTutorial.ps1'
        'Ansichten/InformationsMenue.ps1'
        'Ansichten/ServiceMenue.ps1'
        'Ansichten/ZugBuilder.ps1'
        'Daten/Einstieg.json'
        'Daten/Einstieg.schema.json'
        'Daten/Shop.json'
        'Daten/Shop.schema.json'
        'Daten/Upgrades.json'
        'Daten/Upgrades.schema.json'
        'Depot.psd1'
        'Depot.psm1'
        'DepotHub.ps1'
        'DepotMenue.ps1'
        'DepotService.ps1'
        'Shop/KaufMenue.ps1'
        'Shop/KaufAktionen.ps1'
        'Shop/MarktMenue.ps1'
        'Shop/VertragsMenue.ps1'
    )
}
