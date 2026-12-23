#requires -Version 7.6
<#
Ablauf.psm1 - Ablauf und Eingabe im Kampf: wer wann handelt und was angezeigt wird.
Ein richtiges PowerShell-Modul: eigene Session-Scope und explizite Exporte.
Die .ps1-Unterdateien sind interne Kapitel und KEINE einzelnen Module.
#>

Import-Module (Join-Path $PSScriptRoot '../../Gemeinsam/Gemeinsam.psd1') -ErrorAction Stop

Import-Module (Join-Path $PSScriptRoot '../../Einstellungen/Einstellungen.psd1') -ErrorAction Stop
$script:DisplaySession = Get-JrpgSession
$script:Prefs = $script:DisplaySession.Options

Import-Module (Join-Path $PSScriptRoot '../../Zug/Zug.psd1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '../../Anzeige/Anzeige.psd1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '../../Speicher/Speicher.psd1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '../../Strecke/Strecke.psd1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '../Regeln/Regeln.psd1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '../../Wirtschaft/Wirtschaft.psd1') -ErrorAction Stop -DisableNameChecking

. (Join-Path $PSScriptRoot 'Runden.ps1')
. (Join-Path $PSScriptRoot 'Kampfauswahl.ps1')
. (Join-Path $PSScriptRoot 'AktionsErgebnis.ps1')
. (Join-Path $PSScriptRoot 'SpielerAktionen.ps1')
. (Join-Path $PSScriptRoot 'Kampfphasen.ps1')
. (Join-Path $PSScriptRoot 'Kampfmenue.ps1')
. (Join-Path $PSScriptRoot 'Kampfergebnis.ps1')

# Die öffentliche Schnittstelle steht ausschliesslich unter FunctionsToExport
# in der gleichnamigen .psd1-Datei. Alle internen Hilfsfunktionen bleiben privat.

# Kompatibilität für ältere Funktionsaufrufe; neuer Code benutzt Verb-Noun.
Set-Alias -Name 'Battle-Loop' -Value 'Start-BattleLoop'
Set-Alias -Name 'Turn-Start' -Value 'Initialize-BattleTurn'
Set-Alias -Name 'Enemy-Turn' -Value 'Invoke-EnemyTurn'
