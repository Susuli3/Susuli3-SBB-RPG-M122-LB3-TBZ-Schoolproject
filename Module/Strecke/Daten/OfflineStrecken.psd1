@{
    # Dieselbe Test- und Fallbackstrecke wie in v1.1R.
    Source          = 'OFFLINE / SIMULIERT'
    Category        = 'IR'
    Formation       = @()
    FormationSource = 'SIMULIERT'

    # Abstand fuer die neue Offline-Snapshot-Fahrt (in Spielzuegen).
    SnapshotTurnsToDestination = 3

    Stages = @(
        @{ Name = 'Zürich HB (Bahnhof)';       Station = $true;  Delay = 2; Occupancy = 2; Construction = $false }
        @{ Name = 'Freie Strecke (Baustelle)'; Station = $false; Delay = 5; Occupancy = 3; Construction = $true  }
        @{ Name = 'Olten (Bahnhof)';           Station = $true;  Delay = 0; Occupancy = 1; Construction = $false }
    )
}
