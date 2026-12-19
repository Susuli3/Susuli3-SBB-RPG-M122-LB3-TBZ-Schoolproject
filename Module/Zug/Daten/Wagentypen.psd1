@{
    # Diese Werte gelten pro Stockwerk oder pro Passagier.
    # Das Spiel speichert weiterhin konkrete Wagen und ihre Passagiere in JSON.
    Second = @{
        Name                   = '2. Klasse'
        CapacityPerDeck        = 40
        HitPointsPerPassenger  = 2.0
        AttackPerPassenger     = 0.35
        Price                  = 45
        ShopDescription        = 'Robuster Standardwagen: viele Passagiere, viel HP, wenig Schaden.'
        EffectDescription      = 'Viele Plätze, viel HP, wenig Schaden.'
        DoubleDeckDescription  = 'Viele Plätze, viel HP, wenig Schaden. Doppelstock = extra Kapazität.'
    }

    First = @{
        Name                   = '1. Klasse'
        CapacityPerDeck        = 24
        HitPointsPerPassenger  = 1.3
        AttackPerPassenger     = 1.05
        Price                  = 55
        ShopDescription        = 'Komfortwagen: weniger Plätze, dafür hoher Schaden pro Passagier.'
        EffectDescription      = 'Weniger Plätze, dafür hoher Schaden.'
        DoubleDeckDescription  = 'Weniger Plätze, dafür hoher Schaden. Doppelstock = mehr Komfort-Plätze.'
    }

    Restaurant = @{
        StructuralHitPoints    = 20
        Name                   = 'Restaurant'
        CapacityPerDeck        = 0
        HitPointsPerPassenger  = 0.0
        AttackPerPassenger     = 0.0
        Price                  = 75
        ShopDescription        = 'Supportwagen: produziert 1 Essen pro Runde im Kampf.'
        EffectDescription      = 'Produziert pro eigener Runde 1 Essen. Essen heilt im Kampf.'
    }
}
