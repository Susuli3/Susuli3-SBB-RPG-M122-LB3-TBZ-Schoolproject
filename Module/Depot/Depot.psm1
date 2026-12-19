#requires -Version 5.1
<#
Depot.psm1 - Shop, Upgrades, manuelle Recovery und Depot-Bildschirm.
Ein richtiges PowerShell-Modul: eigener Scope; Exporte definiert das Manifest.
Die .ps1-Unterdateien sind interne Kapitel und KEINE einzelnen Module.
#>

Import-Module (Join-Path $PSScriptRoot '..\Zug\Zug.psd1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '..\Anzeige\Anzeige.psd1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '..\Speicher\Speicher.psd1') -ErrorAction Stop -DisableNameChecking

. (Join-Path $PSScriptRoot 'DepotService.ps1')
. (Join-Path $PSScriptRoot 'DepotMenue.ps1')

# Die öffentliche Schnittstelle wird nur im passenden .psd1-Manifest gepflegt.
