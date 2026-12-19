#requires -Version 5.1
<#
OfflineStrecken.ps1 - Live-Fahrplan, Offline-Daten und Gegnerformationen. Nur hier gibt es HTTP-Aufrufe.
Diese Datei wird nur von Strecke.psm1 geladen. Nicht direkt starten.
#>

#>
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

