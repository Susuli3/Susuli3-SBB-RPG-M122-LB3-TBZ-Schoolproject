@{
    # MANIFEST: Metadaten, Versionsangaben und oeffentliche Exporte.
    RootModule        = 'Zug.psm1'
    ModuleVersion     = '1.0.0'
    GUID              = '381f6475-bb96-56cb-8a44-5d208c3be130'
    Author            = 'SBB-JRPG Team'
    Description       = 'Zuege, Wagen, Passagiere, Werte und Entgleisung.'
    PowerShellVersion = '5.1'

    # Oeffentliche Funktionen sind explizit aufgelistet.
    # Bei neuen Exporten auch die Liste in der .psm1 aktualisieren.
    FunctionsToExport = @(
        'Get-WagonDefinition'
        'Get-PassengerItemDefinition'
        'New-Wagon'
        'Get-NextTrainEvolution'
        'New-Train'
        'Derail-Wagon'
        'Restore-Wagons'
        'Attach-Wagon'
        'Has-Restaurant'
        'Random-Number'
        'Limit'
        'Get-Stats'
        'Clamp-HP'
        'Eject-Passengers'
        'Add-Passengers'
        'Use-PassengerItem'
    )
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()

    # Interne .ps1-Dateien werden weiterhin von der .psm1 geladen.
    FileList = @(
        'Definitionen.ps1'
        'Daten\Wagentypen.psd1'
        'Daten\Zugtypen.psd1'
        'Daten\Personengruppen.psd1'
        'Zug-Manifest.psd1'
        'Zug.psm1'
        'Passagiere.ps1'
        'Wagen.ps1'
        'Werte.ps1'
    )
}
