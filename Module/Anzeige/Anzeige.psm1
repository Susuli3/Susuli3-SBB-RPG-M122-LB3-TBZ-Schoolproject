#requires -Version 5.1
<#
Anzeige.psm1 - Konsolenanzeige und Logs. Keine Kampfregeln und kein Speichern.
Ein richtiges PowerShell-Modul: eigene Session-Scope und explizite Exporte.
Die .ps1-Unterdateien sind interne Kapitel und KEINE einzelnen Module.
#>

Import-Module (Join-Path $PSScriptRoot '..\Zug\Zug.psd1') -ErrorAction Stop -DisableNameChecking

. (Join-Path $PSScriptRoot 'Konsole.ps1')
. (Join-Path $PSScriptRoot 'Raster.ps1')
. (Join-Path $PSScriptRoot 'Meldungen.ps1')
. (Join-Path $PSScriptRoot 'Zuganzeigen.ps1')

# Nur diese Funktionen dürfen andere Module, Tests und CLI aufrufen.
Export-ModuleMember -Function @(
    'Say',
    'Clear-ScreenSafe',
    'Show-Section',
    'Show-Subsection',
    'Show-MenuOption',
    'Format-InlineFields',
    'Format-AlignedRows',
    'Show-InlineFields',
    'Format-MenuOptions',
    'Show-MenuOptions',
    'Pause-Info',
    'Read-Choice',
    'Add-GameLog',
    'Add-EnemyLog',
    'Show-BattleLogs',
    'Show-RecentLog',
    'Wagon-Label',
    'Wagon-EffectText',
    'Person-ItemDescription',
    'Show-BattleSummary',
    'Show-DepotTrainSummary',
    'Show-WagonGrid',
    'Show-Train',
    'Show-Stage',
    'Get-RouteSourceLabel'
)
