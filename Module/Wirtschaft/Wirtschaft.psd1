@{
    RootModule = 'Wirtschaft.psm1'
    ModuleVersion     = '0.23.0'
    GUID = 'b177de12-9d6a-4458-8209-0b61115a450c'
    Author = 'SBB-JRPG Team'
    Description = 'Dynamische Preise, Marktbestand, Auftraege, Ruf und Kampfabrechnung.'
    PowerShellVersion = '7.6'
    CompatiblePSEditions = @('Core')
    FunctionsToExport = @(
        'Get-JourneyLetters'
        'Complete-JourneyLetter'
        'Initialize-EconomyState', 'Get-ShopPrice', 'Get-ShopStock',
        'Complete-MarketPurchase', 'Complete-WagonResale', 'Complete-BattleMarketCycle',
        'Use-MarketCooling', 'Roll-MarketLoot', 'Get-UpgradePrice',
        'Get-UpgradeMaximum', 'Get-ContractCatalog', 'Start-SupplierContract',
        'Update-SupplierContract', 'Get-RegionCatalog', 'Test-RegionAccess', 'Select-GameRegion',
        'Get-EvolutionProgress', 'Format-EvolutionRequirements', 'Get-CareerRouteKey', 'Get-CareerDestination', 'Complete-CareerJourney', 'Get-BossUnlocked', 'New-PerformanceRecord', 'Get-BattleSettlement',
        'Apply-BattleSettlement', 'Get-InspectionFine'
    )
    CmdletsToExport = @()
    VariablesToExport = @()
    AliasesToExport = @()
    FileList = @(
        'Daten/Fahrtenbuch.xml'
        'Daten/Fahrtenbuch.xsd'
        'Daten/Fahrtenbuch.scxml'
        'Logik/Fahrtenbuch.ps1'
        'Daten/Wirtschaft.json'
        'Daten/Wirtschaft.schema.json'
        'Logik/Auftraege.ps1'
        'Logik/Kampfabrechnung.ps1'
        'Logik/Markt.ps1'
        'Logik/Regionen.ps1'
        'Logik/Karriere.ps1'
        'Wirtschaft.psd1'
        'Wirtschaft.psm1'
    )
}
