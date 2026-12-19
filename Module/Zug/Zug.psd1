@{
    # Eindeutiger Modulname und konstante Identitaet fuer neue Releases.
    RootModule        = 'Zug.psm1'
    ModuleVersion     = '1.0.0'
    GUID              = '381f6475-bb96-56cb-8a44-5d208c3be130'
    Author            = 'SBB-JRPG Team'
    Description       = 'Zuege, Wagen, Passagiere, Werte und Entgleisung.'
    PowerShellVersion = '5.1'

    # Oeffentliche Funktionen sind explizit aufgelistet.
    # Bei neuen Exporten auch die Liste in der .psm1 aktualisieren.
    FunctionsToExport = @(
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
        'Zug.psd1'
        'Zug.psm1'
        'Passagiere.ps1'
        'Wagen.ps1'
        'Werte.ps1'
    )
}
