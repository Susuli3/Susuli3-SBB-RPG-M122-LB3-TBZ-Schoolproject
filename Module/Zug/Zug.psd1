@{
    # MANIFEST: Metadaten, Versionsangaben und oeffentliche Exporte.
    RootModule        = 'Zug.psm1'
    ModuleVersion     = '0.20.2.1'
    GUID              = '381f6475-bb96-56cb-8a44-5d208c3be130'
    Author            = 'SBB-JRPG Team'
    Description       = 'Zuege, Wagen, Passagiere, Werte und Entgleisung.'
    PowerShellVersion = '7.6'
    CompatiblePSEditions = @('Core')

    # Oeffentliche Funktionen sind explizit aufgelistet.
    # Einzige öffentliche Exportliste: die .psm1 wiederholt sie nicht.
    FunctionsToExport = @(
        'Get-WagonDefinition'
        'Get-WagonLabel'
        'Get-WagonMaximumHP'
        # Benoetigt fuer die Migration alter Spielstaende im Speicher-Modul.
        'Initialize-WagonHealth'
        'Sync-TrainHealth'
        'Set-TrainHealth'
        'Add-WagonDamage'
        'Add-WagonHealing'
        'Update-WagonPassengerHealth'
        'Get-PassengerItemDefinition'
        'New-Wagon'
        'Get-NextTrainEvolution'
        'New-Train'
        'Derail-Wagon'
        'Restore-Wagons'
        'Attach-Wagon'
        'Store-Wagon'
        'Get-TrainWagonLimit'
        'Equip-OwnedWagon'
        'Move-Wagon'
        'Test-ActiveRestaurant'
        'Get-GameRandomNumber'
        'Limit-GameValue'
        'Get-Stats'
        'Limit-TrainHealth'
        'Eject-Passengers'
        'Add-Passengers'
        'Invoke-PassengerItemAction'
        'Use-PassengerItem'
        'Shuffle-InvalidTickets'
        'Move-VIPPassengers'
        'Invalidate-ClassTickets'
        'Get-ClassAttack'
    )
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @(
        'Has-Restaurant'
        'Random-Number'
        'Clamp-HP'
        'Limit'
    )

    # Interne .ps1-Dateien werden weiterhin von der .psm1 geladen.
    FileList = @(
        'Daten/Personengruppen.json'
        'Daten/Personengruppen.schema.json'
        'Daten/Wagentypen.json'
        'Daten/Wagentypen.schema.json'
        'Daten/Zugtypen.json'
        'Daten/Zugtypen.schema.json'
        'Definitionen.ps1'
        'Gesundheit.ps1'
        'Passagiere.ps1'
        'Wagen.ps1'
        'Werte.ps1'
        'Zug.psd1'
        'Zug.psm1'
    )
}
