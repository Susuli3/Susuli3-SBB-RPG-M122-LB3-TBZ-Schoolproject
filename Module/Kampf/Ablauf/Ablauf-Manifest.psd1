@{
    # MANIFEST: Metadaten, Versionsangaben und oeffentliche Exporte.
    RootModule        = 'Ablauf.psm1'
    ModuleVersion     = '1.0.0'
    GUID              = '41658bd1-492a-50ac-afc4-3e947fb59cf8'
    Author            = 'SBB-JRPG Team'
    Description       = 'Rundensteuerung und interaktiver Kampfablauf.'
    PowerShellVersion = '5.1'

    # Oeffentliche Funktionen sind explizit aufgelistet.
    # Bei neuen Exporten auch die Liste in der .psm1 aktualisieren.
    FunctionsToExport = @(
        'Turn-Start'
        'Enemy-Turn'
        'Battle-Loop'
    )
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()

    # Interne .ps1-Dateien werden weiterhin von der .psm1 geladen.
    FileList = @(
        'Ablauf-Manifest.psd1'
        'Ablauf.psm1'
        'Kampfmenue.ps1'
        'Runden.ps1'
    )
}
