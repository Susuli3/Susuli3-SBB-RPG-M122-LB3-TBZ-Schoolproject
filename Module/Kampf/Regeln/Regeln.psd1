@{
    # MANIFEST: Metadaten, Versionsangaben und oeffentliche Exporte.
    RootModule        = 'Regeln.psm1'
    ModuleVersion     = '0.14.0'
    GUID              = 'ed931541-5df1-5a87-9e03-c88b1963023f'
    Author            = 'SBB-JRPG Team'
    Description       = 'Kampfregeln, Schaden, Spezialaktionen und Kampfergebnis.'
    PowerShellVersion = '7.6'
    CompatiblePSEditions = @('Core')

    # Oeffentliche Funktionen sind explizit aufgelistet.
    # Einzige öffentliche Exportliste: die .psm1 wiederholt sie nicht.
    FunctionsToExport = @(
        'Deal-Damage'
        'Action-Attack'
        'Action-Derail'
        'Action-Eat'
        'Action-Defend'
        'Action-Retreat'
        'New-BattleJourney'
        'Advance-JourneyTurn'
        'Can-Use-Station'
        'Invoke-StationAction'
        'Use-Station'
        'Inspector-Check'
        'Can-Inspect'
        'Get-InspectorSegment'
        'Invoke-WagonAbility'
        'Select-EnemyAction'
        'Begin-Battle'
        'End-Battle'
    )
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()

    # Interne .ps1-Dateien werden weiterhin von der .psm1 geladen.
    FileList = @(
        'BahnhofJoker.ps1'
        'Billetkontrolle.ps1'
        'GegnerKI.ps1'
        'HaltEreignisse.ps1'
        'KampfstartUndEnde.ps1'
        'Regeln.psd1'
        'Regeln.psm1'
        'SchadenUndAktionen.ps1'
        'Wagenfaehigkeiten.ps1'
    )
}
