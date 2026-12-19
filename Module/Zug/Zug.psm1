#requires -Version 5.1
<#
Zug.psm1 - Züge, Wagen, Passagiere und ihre Werte.
Ein richtiges PowerShell-Modul: eigene Session-Scope und explizite Exporte.
Die .ps1-Unterdateien sind interne Kapitel und KEINE einzelnen Module.
#>

# Statische Vorlagen werden nur einmal pro Modulimport eingelesen.
$script:WagonTypes = Import-PowerShellDataFile -Path (Join-Path $PSScriptRoot 'Daten\Wagentypen.psd1') -ErrorAction Stop
$script:TrainEvolutions = Import-PowerShellDataFile -Path (Join-Path $PSScriptRoot 'Daten\Zugtypen.psd1') -ErrorAction Stop
$script:PassengerGroups = Import-PowerShellDataFile -Path (Join-Path $PSScriptRoot 'Daten\Personengruppen.psd1') -ErrorAction Stop

. (Join-Path $PSScriptRoot 'Definitionen.ps1')
. (Join-Path $PSScriptRoot 'Gesundheit.ps1')
. (Join-Path $PSScriptRoot 'Wagen.ps1')
. (Join-Path $PSScriptRoot 'Werte.ps1')
. (Join-Path $PSScriptRoot 'Passagiere.ps1')

# Die öffentliche Schnittstelle steht ausschliesslich unter FunctionsToExport
# in der gleichnamigen .psd1-Datei. Alle internen Hilfsfunktionen bleiben privat.
