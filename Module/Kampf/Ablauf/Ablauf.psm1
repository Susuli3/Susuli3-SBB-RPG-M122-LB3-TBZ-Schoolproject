#requires -Version 5.1
<#
Ablauf.psm1 - Ablauf und Eingabe im Kampf: wer wann handelt und was angezeigt wird.
Ein richtiges PowerShell-Modul: eigener Scope; Exporte definiert das Manifest.
Die .ps1-Unterdateien sind interne Kapitel und KEINE einzelnen Module.
#>

Import-Module (Join-Path $PSScriptRoot '..\..\Zug\Zug.psd1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '..\..\Anzeige\Anzeige.psd1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '..\..\Speicher\Speicher.psd1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '..\..\Strecke\Strecke.psd1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '..\Regeln\Regeln.psd1') -ErrorAction Stop -DisableNameChecking

. (Join-Path $PSScriptRoot 'Runden.ps1')
. (Join-Path $PSScriptRoot 'Kampfmenue.ps1')

# Die öffentliche Schnittstelle wird nur im passenden .psd1-Manifest gepflegt.
