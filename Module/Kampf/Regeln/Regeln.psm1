#requires -Version 7.6
<#
Regeln.psm1 - Berechnungen und Zustandsänderungen. Keine interaktive Menüschleife.
Ein richtiges PowerShell-Modul: eigene Session-Scope und explizite Exporte.
Die .ps1-Unterdateien sind interne Kapitel und KEINE einzelnen Module.
#>

Import-Module (Join-Path $PSScriptRoot '../../Zug/Zug.psd1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '../../Anzeige/Anzeige.psd1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '../../Speicher/Speicher.psd1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '../../Strecke/Strecke.psd1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '../../Wirtschaft/Wirtschaft.psd1') -ErrorAction Stop -DisableNameChecking

. (Join-Path $PSScriptRoot '../../Gemeinsam/FahrtZeit.ps1')
. (Join-Path $PSScriptRoot '../../Gemeinsam/Sprache.ps1')
. (Join-Path $PSScriptRoot 'SchadenUndAktionen.ps1')
. (Join-Path $PSScriptRoot 'HaltEreignisse.ps1')
. (Join-Path $PSScriptRoot 'BahnhofJoker.ps1')
. (Join-Path $PSScriptRoot 'Billetkontrolle.ps1')
. (Join-Path $PSScriptRoot 'Wagenfaehigkeiten.ps1')
. (Join-Path $PSScriptRoot 'GegnerKI.ps1')
. (Join-Path $PSScriptRoot 'KampfstartUndEnde.ps1')

# Die öffentliche Schnittstelle steht ausschliesslich unter FunctionsToExport
# in der gleichnamigen .psd1-Datei. Alle internen Hilfsfunktionen bleiben privat.

# Kompatibilität für ältere Funktionsaufrufe; neuer Code benutzt Verb-Noun.
Set-Alias -Name 'Action-Attack' -Value 'Invoke-TrainAttack'
Set-Alias -Name 'Action-Eat' -Value 'Invoke-TrainHealing'
Set-Alias -Name 'Action-Defend' -Value 'Invoke-TrainDefense'
Set-Alias -Name 'Action-Retreat' -Value 'Stop-BattleRetreat'
Set-Alias -Name 'Deal-Damage' -Value 'Add-TrainDamage'
Set-Alias -Name 'Inspector-Check' -Value 'Invoke-TicketInspection'
Set-Alias -Name 'Can-Inspect' -Value 'Get-TicketInspectionBlockReason'
Set-Alias -Name 'Can-Use-Station' -Value 'Get-StationBlockReason'
Set-Alias -Name 'Begin-Battle' -Value 'Start-Battle'
Set-Alias -Name 'End-Battle' -Value 'Complete-Battle'
Set-Alias -Name 'Advance-JourneyTurn' -Value 'Update-JourneyTurn'
