@{
    # MANIFEST: Metadaten, Versionsangaben und oeffentliche Exporte.
    RootModule        = 'Regeln.psm1'
    ModuleVersion     = '1.0.0'
    GUID              = 'ed931541-5df1-5a87-9e03-c88b1963023f'
    Author            = 'SBB-JRPG Team'
    Description       = 'Kampfregeln, Schaden, Spezialaktionen und Kampfergebnis.'
    PowerShellVersion = '5.1'

    # Oeffentliche Funktionen sind explizit aufgelistet.
    # Bei neuen Exporten auch die Liste in der .psm1 aktualisieren.
    FunctionsToExport = @(
        'Deal-Damage'
        'Action-Attack'
        'Action-Derail'
        'Action-Eat'
        'Action-Defend'
        'Action-Retreat'
        'Can-Use-Station'
        'Use-Station'
        'Inspector-Check'
        'Select-EnemyAction'
        'Begin-Battle'
        'End-Battle'
    )
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()

    # Interne .ps1-Dateien werden weiterhin von der .psm1 geladen.
    FileList = @(
        'Regeln-Manifest.psd1'
        'Regeln.psm1'
        'BahnhofJoker.ps1'
        'Billetkontrolle.ps1'
        'GegnerKI.ps1'
        'KampfstartUndEnde.ps1'
        'SchadenUndAktionen.ps1'
    )
}
