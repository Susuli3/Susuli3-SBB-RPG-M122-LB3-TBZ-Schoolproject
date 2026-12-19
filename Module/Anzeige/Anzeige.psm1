#requires -Version 5.1
<#
Anzeige.psm1 - Konsolenanzeige und Logs. Keine Kampfregeln und kein Speichern.
Ein richtiges PowerShell-Modul: eigener Scope; Exporte definiert das Manifest.
Die .ps1-Unterdateien sind interne Kapitel und KEINE einzelnen Module.
#>

Import-Module (Join-Path $PSScriptRoot '..\Zug\Zug.psd1') -ErrorAction Stop -DisableNameChecking

. (Join-Path $PSScriptRoot 'Konsole.ps1')
. (Join-Path $PSScriptRoot 'Meldungen.ps1')
. (Join-Path $PSScriptRoot 'Zuganzeigen.ps1')

# Die öffentliche Schnittstelle wird nur im passenden .psd1-Manifest gepflegt.
