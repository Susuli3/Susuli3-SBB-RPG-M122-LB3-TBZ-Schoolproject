#requires -Version 7.6
<#
Wirtschaft - Preise, Markt, Aufträge, Reputation und Kampfabrechnung.
Nur Daten und Berechnungen. Keine Konsolenausgabe, keine Speicherdateien.
Die Spiellogik übergibt den aktuellen Game-Zustand ausdrücklich als Parameter.
#>
Import-Module (Join-Path $PSScriptRoot '../Zug/Zug.psd1') -ErrorAction Stop -DisableNameChecking
. (Join-Path $PSScriptRoot '../Gemeinsam/Sprache.ps1')
. (Join-Path $PSScriptRoot '../Gemeinsam/JsonDaten.ps1')
. (Join-Path $PSScriptRoot '../Gemeinsam/XmlDaten.ps1')
$script:EconomyRules = Import-JrpgStaticData (Join-Path $PSScriptRoot 'Daten/Wirtschaft.json') -LegacyHashtable
. (Join-Path $PSScriptRoot 'Logik/Markt.ps1')
. (Join-Path $PSScriptRoot 'Logik/Auftraege.ps1')
. (Join-Path $PSScriptRoot 'Logik/Regionen.ps1')
. (Join-Path $PSScriptRoot 'Logik/Karriere.ps1')
. (Join-Path $PSScriptRoot 'Logik/Kampfabrechnung.ps1')

. (Join-Path $PSScriptRoot 'Logik/Fahrtenbuch.ps1')
