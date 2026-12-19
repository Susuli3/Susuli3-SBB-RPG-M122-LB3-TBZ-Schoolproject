#requires -Version 5.1
<#
Strecke.psm1 - Live-Fahrplan, Offline-Daten und Gegnerformationen. Nur hier gibt es HTTP-Aufrufe.
Ein richtiges PowerShell-Modul: eigene Session-Scope und explizite Exporte.
Die .ps1-Unterdateien sind interne Kapitel und KEINE einzelnen Module.
#>

# Standardwerte für echte API-Abfragen; Launcher kann sie ändern.
$script:From = 'Zürich HB'
$script:To = 'Bern'

Import-Module (Join-Path $PSScriptRoot '..\Zug\Zug-Manifest.psd1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '..\Anzeige\Anzeige-Manifest.psd1') -ErrorAction Stop -DisableNameChecking

# Offline-Strecke und Gegner-Vorlagen sind reine Daten, keine HTTP-Abfragen.
$script:OfflineTrackDefinition = Import-PowerShellDataFile -Path (Join-Path $PSScriptRoot 'Daten\OfflineStrecken.psd1') -ErrorAction Stop
$script:EnemyFormations = Import-PowerShellDataFile -Path (Join-Path $PSScriptRoot 'Daten\Gegnerformationen.psd1') -ErrorAction Stop

. (Join-Path $PSScriptRoot 'Streckenmodelle.ps1')
. (Join-Path $PSScriptRoot 'OfflineStrecken.ps1')
. (Join-Path $PSScriptRoot 'FahrplanAPI.ps1')
. (Join-Path $PSScriptRoot 'Zugformationen.ps1')

# Nur diese Funktionen dürfen andere Module, Tests und CLI aufrufen.
Export-ModuleMember -Function @(
    'New-Stage',
    'Offline-Route',
    'Set-RouteEndpoints',
    'Get-Route',
    'Get-FormationTypes',
    'New-Enemy'
)
