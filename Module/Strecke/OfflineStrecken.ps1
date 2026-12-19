# OfflineStrecken: internes Kapitel von Strecke.psm1 (nicht direkt starten).

# Offline-Route: Liefert drei bewusst simulierte Etappen, die ohne Internet testbar sind.
function Offline-Route {
    [pscustomobject]@{
        Source = 'OFFLINE / SIMULIERT'; Category = 'IR'; Formation = @(); FormationSource = 'SIMULIERT'
        Stages = @(
            (New-Stage 'Zürich HB (Bahnhof)' $true 2 2 $false),
            (New-Stage 'Freie Strecke (Baustelle)' $false 5 3 $true),
            (New-Stage 'Olten (Bahnhof)' $true 0 1 $false)
        )
    }
}

