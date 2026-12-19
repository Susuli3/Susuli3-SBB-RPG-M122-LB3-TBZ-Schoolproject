@{
    # MANIFEST: Metadaten, Versionsangaben und oeffentliche Exporte.
    RootModule        = 'Regeln.psm1'
    ModuleVersion     = '0.20.2.1'
    GUID              = 'ed931541-5df1-5a87-9e03-c88b1963023f'
    Author            = 'SBB-JRPG Team'
    Description       = 'Kampfregeln, Schaden, Spezialaktionen und Kampfergebnis.'
    PowerShellVersion = '7.6'
    CompatiblePSEditions = @('Core')

    # Oeffentliche Funktionen sind explizit aufgelistet.
    # Einzige öffentliche Exportliste: die .psm1 wiederholt sie nicht.
    FunctionsToExport = @(
        'Add-TrainDamage'
        'Invoke-TrainAttack'
        'Invoke-TrainHealing'
        'Invoke-TrainDefense'
        'Stop-BattleRetreat'
        'New-BattleJourney'
        'Update-JourneyTurn'
        'Get-StationBlockReason'
        'Invoke-StationAction'
        'Use-Station'
        'Invoke-TicketInspection'
        'Get-TicketInspectionBlockReason'
        'Get-InspectorSegment'
        'Invoke-WagonAbility'
        'Select-EnemyAction'
        'Start-Battle'
        'Complete-Battle'
    )
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @(
        'Action-Attack'
        'Action-Eat'
        'Action-Defend'
        'Action-Retreat'
        'Deal-Damage'
        'Inspector-Check'
        'Can-Inspect'
        'Can-Use-Station'
        'Begin-Battle'
        'End-Battle'
        'Advance-JourneyTurn'
    )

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
