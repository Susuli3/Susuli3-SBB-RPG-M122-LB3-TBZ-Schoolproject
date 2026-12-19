#requires -Version 5.1
<#
Regeln.psm1 - Berechnungen und Zustandsänderungen. Keine interaktive Menüschleife.
Ein richtiges PowerShell-Modul: eigene Session-Scope und explizite Exporte.
Die .ps1-Unterdateien sind interne Kapitel und KEINE einzelnen Module.
#>

Import-Module (Join-Path $PSScriptRoot '..\..\Zug\Zug.psd1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '..\..\Anzeige\Anzeige.psd1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '..\..\Speicher\Speicher.psd1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '..\..\Strecke\Strecke.psd1') -ErrorAction Stop -DisableNameChecking

. (Join-Path $PSScriptRoot 'SchadenUndAktionen.ps1')
. (Join-Path $PSScriptRoot 'BahnhofJoker.ps1')
. (Join-Path $PSScriptRoot 'Billetkontrolle.ps1')
. (Join-Path $PSScriptRoot 'GegnerKI.ps1')
. (Join-Path $PSScriptRoot 'KampfstartUndEnde.ps1')

# Nur diese Funktionen dürfen andere Module, Tests und CLI aufrufen.
Export-ModuleMember -Function @(
    'Deal-Damage',
    'Action-Attack',
    'Action-Derail',
    'Action-Eat',
    'Action-Defend',
    'Action-Retreat',
    'Can-Use-Station',
    'Use-Station',
    'Inspector-Check',
    'Select-EnemyAction',
    'Begin-Battle',
    'End-Battle'
)
