@{
    # MANIFEST: Metadaten, Versionsangaben und oeffentliche Exporte.
    RootModule        = 'Speicher.psm1'
    ModuleVersion     = '0.24.0'
    GUID              = 'ddd9838f-3f8a-5cad-be42-fcceb2f396e9'
    Author            = 'SBB-JRPG Team'
    Description       = 'Spielstaende, JSON-Speicherung, Backups und Save-Kompatibilitaet.'
    PowerShellVersion = '7.6'
    CompatiblePSEditions = @('Core')

    # Oeffentliche Funktionen sind explizit aufgelistet.
    # Einzige öffentliche Exportliste: die .psm1 wiederholt sie nicht.
    FunctionsToExport = @(
        'New-Game'
        'Set-SaveFile'
        'Get-SaveFile'
        'Write-SaveBackup'
        'Save-Game'
        'Load-Game'
        'Read-SaveGameFile'
        'Update-SaveSchema'
    )
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()

    # Interne .ps1-Dateien werden weiterhin von der .psm1 geladen.
    FileList = @(
        'NeuesSpiel.ps1'
        'SaveSchema.ps1'
        'Sicherungen.ps1'
        'Speicher.psd1'
        'Speicher.psm1'
        'Speicherdateien.ps1'
        'SpielstandLesen.ps1'
        'SpielstandSchreiben.ps1'
    )
}
