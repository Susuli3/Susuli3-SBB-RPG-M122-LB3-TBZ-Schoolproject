@{
    # Historische Daten der alten Schul-/VIP-Items (v0.9 und älter).
    # Nicht mehr im Shop: v0.10-Wagenfähigkeiten kosten kein CHF.
    # Die Tasten S und V sind die bestehenden Inventar-IDs.
    S = @{
        Name              = 'Schülergruppe'
        WagonKind         = 'Second'
        Passengers        = 6
        InventoryProperty = 'SchoolGroups'
        Price             = 12
        Description       = 'Schülergruppe: füllt einen aktiven 2.-Klasse-Wagen mit bis zu 6 Passagieren.'
        ShopDescription   = 'Einsetzbares Personen-Item für 2.-Klasse-Wagen.'
    }

    V = @{
        Name              = 'VIP-Gruppe'
        WagonKind         = 'First'
        Passengers        = 4
        InventoryProperty = 'VIPGroups'
        Price             = 15
        Description       = 'VIP-Gruppe: füllt einen aktiven 1.-Klasse-Wagen mit bis zu 4 Passagieren.'
        ShopDescription   = 'Einsetzbares Personen-Item für 1.-Klasse-Wagen.'
    }
}
