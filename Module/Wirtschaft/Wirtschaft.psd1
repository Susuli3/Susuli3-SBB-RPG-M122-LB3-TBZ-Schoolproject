@{
    RootModule = 'Wirtschaft.psm1'
    ModuleVersion = '0.12.0'
    GUID = 'b177de12-9d6a-4458-8209-0b61115a450c'
    Author = 'SBB-JRPG Team'
    Description = 'Dynamische Preise, Marktbestand, Auftraege, Ruf und Kampfabrechnung.'
    PowerShellVersion = '7.6'
    CompatiblePSEditions = @('Core')
    FunctionsToExport = @(
        'Initialize-EconomyState', 'Get-ShopPrice', 'Get-ShopStock',
        'Complete-MarketPurchase', 'Complete-WagonResale', 'Complete-BattleMarketCycle',
        'Use-MarketCooling', 'Roll-MarketLoot', 'Get-UpgradePrice',
        'Get-UpgradeMaximum', 'Get-ContractCatalog', 'Start-SupplierContract',
        'Update-SupplierContract', 'Get-RegionCatalog', 'Select-GameRegion',
        'Get-BossUnlocked', 'New-PerformanceRecord', 'Get-BattleSettlement',
        'Apply-BattleSettlement', 'Get-InspectionFine'
    )
    CmdletsToExport = @()
    VariablesToExport = @()
    AliasesToExport = @()
}
