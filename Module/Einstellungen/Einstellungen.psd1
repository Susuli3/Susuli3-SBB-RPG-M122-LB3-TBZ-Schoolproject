@{
    RootModule = 'Einstellungen.psm1'
    ModuleVersion = '0.25.0'
    GUID = 'ff318c1c-63f7-4e8b-b26a-6adfff4edf80'
    PowerShellVersion = '7.6'
    CompatiblePSEditions = @('Core')
    FunctionsToExport = @(
        'Get-JrpgSession','Initialize-JrpgPreferences','Save-JrpgPreferences',
        'Reset-JrpgPreferences','Write-JrpgDiagnostic','Start-JrpgDisplay','Stop-JrpgDisplay'
    )
    CmdletsToExport = @()
    AliasesToExport = @()
    VariablesToExport = @()
    FileList = @(
        'Einstellungen.psd1'
        'Einstellungen.psm1'
        'Profil.ps1'
        'Fenster.ps1'
        'Konfiguration/Standard.json'
        'Konfiguration/Einstellungen.schema.json'
        'Konfiguration/Optionen.json'
    )
}
