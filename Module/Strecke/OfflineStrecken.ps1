#requires -Version 7.6
<#
OfflineStrecken.ps1 - Offline-Strecke
Definiert die simulierten Etappen als Fallback und für die Tests.

Diese Implementierungsdatei wird von Strecke.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Get-OfflineRoute: Liefert drei bewusst simulierte Etappen, die ohne Internet testbar sind.
function Get-OfflineRoute {
    # Frische Etappenobjekte pro Aufruf: die Vorlage selbst bleibt unveraendert.
    $stages = foreach ($stageDefinition in $script:OfflineTrackDefinition.Stages) {
        New-Stage `
            ([string]$stageDefinition.Name) `
            ([bool]$stageDefinition.Station) `
            ([int]$stageDefinition.Delay) `
            ([int]$stageDefinition.Occupancy) `
            ([bool]$stageDefinition.Construction)
    }

    return [pscustomobject]@{
        Source = [string]$script:OfflineTrackDefinition.Source
        Category = [string]$script:OfflineTrackDefinition.Category
        Formation = @($script:OfflineTrackDefinition.Formation)
        FormationSource = [string]$script:OfflineTrackDefinition.FormationSource
        Stages = @($stages)
    }
}
