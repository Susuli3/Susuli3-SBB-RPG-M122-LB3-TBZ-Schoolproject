#requires -Version 7.6
<#
Depot.psm1 - Shop, Upgrades, manuelle Recovery und Depot-Bildschirm.
Ein richtiges PowerShell-Modul: eigene Session-Scope und explizite Exporte.
Die .ps1-Unterdateien sind interne Kapitel und KEINE einzelnen Module.
#>

Import-Module (Join-Path $PSScriptRoot '../Einstellungen/Einstellungen.psd1') -ErrorAction Stop
$script:DisplaySession = Get-JrpgSession
$script:Prefs = $script:DisplaySession.Options

Import-Module (Join-Path $PSScriptRoot '../Zug/Zug.psd1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '../Anzeige/Anzeige.psd1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '../Speicher/Speicher.psd1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '../Wirtschaft/Wirtschaft.psd1') -ErrorAction Stop -DisableNameChecking

. (Join-Path $PSScriptRoot '../Gemeinsam/Sprache.ps1')
. (Join-Path $PSScriptRoot '../Gemeinsam/JsonDaten.ps1')

# Depot-Preise werden zentral verwaltet, nicht mehr im Menue dupliziert.
$script:DepotUpgrades = Import-JrpgStaticData (Join-Path $PSScriptRoot 'Daten/Upgrades.json')
$script:TutorialDefinition = Import-JrpgStaticData (Join-Path $PSScriptRoot 'Daten/Einstieg.json')
$script:ShopDefinition = Import-JrpgStaticData (Join-Path $PSScriptRoot 'Daten/Shop.json')

. (Join-Path $PSScriptRoot 'DepotService.ps1')
. (Join-Path $PSScriptRoot 'DepotMenue.ps1')
. (Join-Path $PSScriptRoot 'Shop/MarktMenue.ps1')
. (Join-Path $PSScriptRoot 'Shop/VertragsMenue.ps1')
. (Join-Path $PSScriptRoot 'Shop/KaufAktionen.ps1')
. (Join-Path $PSScriptRoot 'Shop/KaufMenue.ps1')
. (Join-Path $PSScriptRoot 'DepotHub.ps1')
. (Join-Path $PSScriptRoot 'Ansichten/ZugBuilder.ps1')
. (Join-Path $PSScriptRoot 'Ansichten/ServiceMenue.ps1')
. (Join-Path $PSScriptRoot 'Ansichten/EinstiegsTutorial.ps1')
. (Join-Path $PSScriptRoot 'Ansichten/InformationsMenue.ps1')

# Die öffentliche Schnittstelle steht ausschliesslich unter FunctionsToExport
# in der gleichnamigen .psd1-Datei. Alle internen Hilfsfunktionen bleiben privat.

# Kompatibilität für ältere Funktionsaufrufe; neuer Code benutzt Verb-Noun.
Set-Alias -Name 'Shop-Loop' -Value 'Start-ShopLoop'
Set-Alias -Name 'Depot-Loop' -Value 'Start-DepotLoop'
Set-Alias -Name 'Service-Loop' -Value 'Start-ServiceLoop'
Set-Alias -Name 'Builder-Loop' -Value 'Start-BuilderLoop'
