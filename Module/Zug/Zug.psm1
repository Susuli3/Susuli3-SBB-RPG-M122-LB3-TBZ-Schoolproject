#requires -Version 7.6
<#
Zug.psm1 - Züge, Wagen, Passagiere und ihre Werte.
Ein richtiges PowerShell-Modul: eigene Session-Scope und explizite Exporte.
Die .ps1-Unterdateien sind interne Kapitel und KEINE einzelnen Module.
#>

. (Join-Path $PSScriptRoot '../Gemeinsam/Sprache.ps1')
. (Join-Path $PSScriptRoot '../Gemeinsam/JsonDaten.ps1')

# Statische Vorlagen werden nur einmal pro Modulimport eingelesen.
$script:WagonTypes = Import-JrpgStaticData (Join-Path $PSScriptRoot 'Daten/Wagentypen.json')
$script:TrainEvolutions = Import-JrpgStaticData (Join-Path $PSScriptRoot 'Daten/Zugtypen.json')
$script:PassengerGroups = Import-JrpgStaticData (Join-Path $PSScriptRoot 'Daten/Personengruppen.json')

. (Join-Path $PSScriptRoot 'Definitionen.ps1')
. (Join-Path $PSScriptRoot 'Gesundheit.ps1')
. (Join-Path $PSScriptRoot 'Wagen.ps1')
. (Join-Path $PSScriptRoot 'Werte.ps1')
. (Join-Path $PSScriptRoot 'Passagiere.ps1')

# Die öffentliche Schnittstelle steht ausschliesslich unter FunctionsToExport
# in der gleichnamigen .psd1-Datei. Alle internen Hilfsfunktionen bleiben privat.

# Kompatibilität für ältere Funktionsaufrufe; neuer Code benutzt Verb-Noun.
Set-Alias -Name 'Has-Restaurant' -Value 'Test-ActiveRestaurant'
Set-Alias -Name 'Random-Number' -Value 'Get-GameRandomNumber'
Set-Alias -Name 'Clamp-HP' -Value 'Limit-TrainHealth'
Set-Alias -Name 'Limit' -Value 'Limit-GameValue'
