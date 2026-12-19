#requires -Version 5.1
<#
Zug.psm1 - Züge, Wagen, Passagiere und ihre Werte.
Ein richtiges PowerShell-Modul: eigener Scope; Exporte definiert das Manifest.
Die .ps1-Unterdateien sind interne Kapitel und KEINE einzelnen Module.
#>

. (Join-Path $PSScriptRoot 'Wagen.ps1')
. (Join-Path $PSScriptRoot 'Werte.ps1')
. (Join-Path $PSScriptRoot 'Passagiere.ps1')

# Die öffentliche Schnittstelle wird nur im passenden .psd1-Manifest gepflegt.
