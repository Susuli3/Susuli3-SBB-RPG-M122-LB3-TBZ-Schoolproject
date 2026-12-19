#requires -Version 5.1
<#
OfflineStrecken.ps1 - Offline-Strecke
Definiert die simulierten Etappen als Fallback und für die Tests.

Diese Implementierungsdatei wird von Strecke.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Offline-Route: Liefert drei bewusst simulierte Etappen, die ohne Internet testbar sind.
function Offline-Route {
    [pscustomobject]@{
        Source = 'OFFLINE / SIMULIERT'
        Category = 'IR'
        Formation = @()
        FormationSource = 'SIMULIERT'
        Stages = @(
            (New-Stage 'Zürich HB (Bahnhof)' $true 2 2 $false),
            (New-Stage 'Freie Strecke (Baustelle)' $false 5 3 $true),
            (New-Stage 'Olten (Bahnhof)' $true 0 1 $false)
        )
    }
}
