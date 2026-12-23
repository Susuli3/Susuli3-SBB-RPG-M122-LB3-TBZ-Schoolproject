@{
    RootModule = 'Gemeinsam.psm1'
    ModuleVersion = '0.25.0'
    GUID = '33dcb515-693a-47cc-b8b8-d9358e19f492'
    Author = 'SBB-JRPG Team'
    Description = 'Textkatalog und gemeinsame Leser für JSON, XML und Markdown.'
    PowerShellVersion = '7.6'
    CompatiblePSEditions = @('Core')
    FunctionsToExport = @(
        'Get-GameText'
        'Get-JrpgVersion'
        'Import-JrpgStaticData'
        'Import-JrpgMarkdownDocument'
        'Read-JrpgXml'
    )
    CmdletsToExport = @()
    AliasesToExport = @()
    VariablesToExport = @()
    FileList = @(
        'Gemeinsam.psd1'
        'Gemeinsam.psm1'
        'Sprache.ps1'
        'JsonDaten.ps1'
        'XmlDaten.ps1'
        'MarkdownDaten.ps1'
    )
}
