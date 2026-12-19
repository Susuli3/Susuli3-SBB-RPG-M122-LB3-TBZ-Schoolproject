#requires -Version 7.6
<#
Wirtschaft - Preise, Markt, Aufträge, Reputation und Kampfabrechnung.
Nur Daten und Berechnungen. Keine Konsolenausgabe, keine Speicherdateien.
Die Spiellogik übergibt den aktuellen Game-Zustand ausdrücklich als Parameter.
#>
Import-Module (Join-Path $PSScriptRoot '../Zug/Zug.psd1') -ErrorAction Stop -DisableNameChecking
$script:EconomyRules = Import-PowerShellDataFile -Path (Join-Path $PSScriptRoot 'Daten/Wirtschaft.psd1') -ErrorAction Stop
. (Join-Path $PSScriptRoot '../Gemeinsam/Sprache.ps1')
. (Join-Path $PSScriptRoot 'Logik/Markt.ps1')
. (Join-Path $PSScriptRoot 'Logik/Auftraege.ps1')
. (Join-Path $PSScriptRoot 'Logik/Regionen.ps1')
. (Join-Path $PSScriptRoot 'Logik/Kampfabrechnung.ps1')
