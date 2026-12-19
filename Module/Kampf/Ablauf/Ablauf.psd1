@{
    # MANIFEST: Metadaten, Versionsangaben und oeffentliche Exporte.
    RootModule        = 'Ablauf.psm1'
    ModuleVersion     = '0.20.2.1'
    GUID              = '41658bd1-492a-50ac-afc4-3e947fb59cf8'
    Author            = 'SBB-JRPG Team'
    Description       = 'Rundensteuerung und interaktiver Kampfablauf.'
    PowerShellVersion = '7.6'
    CompatiblePSEditions = @('Core')

    # Oeffentliche Funktionen sind explizit aufgelistet.
    # Einzige öffentliche Exportliste: die .psm1 wiederholt sie nicht.
    FunctionsToExport = @(
        'Initialize-BattleTurn'
        'Get-RegionalEnemyAttackPercentage'
        'Invoke-EnemyTurn'
        'Start-BattleLoop'
        'Initialize-BattleRound'
        'Submit-BattlePlayerAction'
        'Invoke-PendingEnemyTurn'
        'Complete-BattleRound'
    )
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @(
        'Battle-Loop'
        'Turn-Start'
        'Enemy-Turn'
    )

    # Interne .ps1-Dateien werden weiterhin von der .psm1 geladen.
    FileList = @(
        'Ablauf.psd1'
        'Ablauf.psm1'
        'Kampfergebnis.ps1'
        'Kampfauswahl.ps1'
        'Kampfmenue.ps1'
        'AktionsErgebnis.ps1'
        'SpielerAktionen.ps1'
        'Kampfphasen.ps1'
        'Runden.ps1'
    )
}
