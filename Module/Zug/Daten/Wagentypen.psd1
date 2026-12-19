@{
    # Diese Werte gelten pro Stockwerk oder pro Passagier.
    # Das Spiel speichert weiterhin konkrete Wagen und ihre Passagiere in JSON.
    Second = @{
        Name                   = '2. Klasse'
        CapacityPerDeck        = 40
        HitPointsPerPassenger  = 2.0
        AttackPerPassenger     = 0.35
        Price                  = 45
    }

    First = @{
        Name                   = '1. Klasse'
        CapacityPerDeck        = 24
        HitPointsPerPassenger  = 1.3
        AttackPerPassenger     = 1.05
        Price                  = 55
    }

    Restaurant = @{
        Name                   = 'Restaurant'
        CapacityPerDeck        = 0
        HitPointsPerPassenger  = 0.0
        AttackPerPassenger     = 0.0
        Price                  = 75
    }
}
