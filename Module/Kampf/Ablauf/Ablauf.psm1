#requires -Version 5.1
<#
Ablauf.psm1 - Ablauf und Eingabe im Kampf: wer wann handelt und was angezeigt wird.
Ein richtiges PowerShell-Modul: eigene Session-Scope und explizite Exporte.
Die .ps1-Unterdateien sind interne Kapitel und KEINE einzelnen Module.
#>

Import-Module (Join-Path $PSScriptRoot '..\..\Zug\Zug-Manifest.psd1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '..\..\Anzeige\Anzeige-Manifest.psd1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '..\..\Speicher\Speicher-Manifest.psd1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '..\..\Strecke\Strecke-Manifest.psd1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '..\Regeln\Regeln-Manifest.psd1') -ErrorAction Stop -DisableNameChecking

. (Join-Path $PSScriptRoot 'Runden.ps1')
. (Join-Path $PSScriptRoot 'Kampfmenue.ps1')

# Nur diese Funktionen dürfen andere Module, Tests und CLI aufrufen.
Export-ModuleMember -Function @(
    'Turn-Start',
    'Enemy-Turn',
    'Battle-Loop'
)
