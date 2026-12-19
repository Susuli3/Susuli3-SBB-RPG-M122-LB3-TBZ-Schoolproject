#requires -Version 5.1
<#
Depot.psm1 - Shop, Upgrades, manuelle Recovery und Depot-Bildschirm.
Ein richtiges PowerShell-Modul: eigene Session-Scope und explizite Exporte.
Die .ps1-Unterdateien sind interne Kapitel und KEINE einzelnen Module.
#>

Import-Module (Join-Path $PSScriptRoot '..\Zug\Zug.psm1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '..\Anzeige\Anzeige.psm1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '..\Speicher\Speicher.psm1') -ErrorAction Stop -DisableNameChecking

. (Join-Path $PSScriptRoot 'DepotService.ps1')
. (Join-Path $PSScriptRoot 'DepotMenue.ps1')

# Nur diese Funktionen dürfen andere Module, Tests und CLI aufrufen.
Export-ModuleMember -Function @(
    'Buy-Item',
    'Repair-TrainAtDepot',
    'Depot-Loop'
)
