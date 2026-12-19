#requires -Version 7.6
<#
Strecke.psm1 - Live-Fahrplan, Offline-Daten und Gegnerformationen. Nur hier gibt es HTTP-Aufrufe.
Ein richtiges PowerShell-Modul: eigene Session-Scope und explizite Exporte.
Die .ps1-Unterdateien sind interne Kapitel und KEINE einzelnen Module.
#>

# Standardwerte für echte API-Abfragen; Launcher kann sie ändern.
$script:From = 'Zürich HB'
$script:To = 'Bern'

Import-Module (Join-Path $PSScriptRoot '../Einstellungen/Einstellungen.psd1') -ErrorAction Stop
$script:DisplaySession = Get-JrpgSession
$script:Prefs = $script:DisplaySession.Options

Import-Module (Join-Path $PSScriptRoot '../Zug/Zug.psd1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '../Anzeige/Anzeige.psd1') -ErrorAction Stop -DisableNameChecking

# Offline-Strecke und Gegner-Vorlagen sind reine Daten, keine HTTP-Abfragen.
. (Join-Path $PSScriptRoot '../Gemeinsam/Sprache.ps1')
. (Join-Path $PSScriptRoot '../Gemeinsam/JsonDaten.ps1')
. (Join-Path $PSScriptRoot '../Gemeinsam/XmlDaten.ps1')
$script:OfflineTrackDefinition = Import-JrpgStaticData (Join-Path $PSScriptRoot 'Daten/OfflineStrecken.json') -LegacyHashtable
$script:EnemyFormations = Import-JrpgStaticData (Join-Path $PSScriptRoot 'Daten/Gegnerformationen.json') -LegacyHashtable

. (Join-Path $PSScriptRoot 'Streckenmodelle.ps1')
. (Join-Path $PSScriptRoot 'Halteplan.ps1')
. (Join-Path $PSScriptRoot 'Weltkarte.ps1')
. (Join-Path $PSScriptRoot 'OfflineStrecken.ps1')
. (Join-Path $PSScriptRoot 'FahrplanAPI.ps1')
. (Join-Path $PSScriptRoot 'Zugformationen.ps1')

# Die öffentliche Schnittstelle steht ausschliesslich unter FunctionsToExport
# in der gleichnamigen .psd1-Datei. Alle internen Hilfsfunktionen bleiben privat.

# Kompatibilität für ältere Funktionsaufrufe; neuer Code benutzt Verb-Noun.
Set-Alias -Name 'Offline-Route' -Value 'Get-OfflineRoute'

. (Join-Path $PSScriptRoot 'RailML.ps1')
