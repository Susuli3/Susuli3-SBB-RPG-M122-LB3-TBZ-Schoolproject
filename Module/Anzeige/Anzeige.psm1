#requires -Version 7.6
<#
Anzeige.psm1 - Konsolenanzeige und Logs. Keine Kampfregeln und kein Speichern.
Ein richtiges PowerShell-Modul: eigene Session-Scope und explizite Exporte.
Die .ps1-Unterdateien sind interne Kapitel und KEINE einzelnen Module.
#>

Import-Module (Join-Path $PSScriptRoot '../Einstellungen/Einstellungen.psd1') -ErrorAction Stop
$script:DisplaySession = Get-JrpgSession
$script:Prefs = $script:DisplaySession.Options

Import-Module (Join-Path $PSScriptRoot '../Zug/Zug.psd1') -ErrorAction Stop -DisableNameChecking

. (Join-Path $PSScriptRoot '../Gemeinsam/Sprache.ps1')
. (Join-Path $PSScriptRoot '../Gemeinsam/JsonDaten.ps1')
. (Join-Path $PSScriptRoot '../Gemeinsam/XmlDaten.ps1')
. (Join-Path $PSScriptRoot '../Gemeinsam/MarkdownDaten.ps1')
. (Join-Path $PSScriptRoot 'Konsole/Ausgabe.ps1')
. (Join-Path $PSScriptRoot 'Konsole.ps1')
. (Join-Path $PSScriptRoot 'Konsole/DetailPixel.ps1')
. (Join-Path $PSScriptRoot 'Konsole/VisualDaten.ps1')
. (Join-Path $PSScriptRoot 'Konsole/TerminalStil.ps1')
. (Join-Path $PSScriptRoot 'Konsole/MarkdownAnzeige.ps1')
. (Join-Path $PSScriptRoot 'Konsole/Gesundheitsanzeige.ps1')
. (Join-Path $PSScriptRoot 'Konsole/Animationen.ps1')
. (Join-Path $PSScriptRoot 'Raster.ps1')
. (Join-Path $PSScriptRoot 'Konsole/BildschirmLayout.ps1')
. (Join-Path $PSScriptRoot 'Navigation/Tastatur.ps1')
. (Join-Path $PSScriptRoot 'Konsole/ZugArt.ps1')
. (Join-Path $PSScriptRoot 'Konsole/Produktansicht.ps1')
. (Join-Path $PSScriptRoot 'WagenRaster.ps1')
. (Join-Path $PSScriptRoot 'Meldungen.ps1')
. (Join-Path $PSScriptRoot 'Zuganzeigen.ps1')
. (Join-Path $PSScriptRoot 'Streckenanzeigen.ps1')
. (Join-Path $PSScriptRoot 'Weltkarte/Relief.ps1')
. (Join-Path $PSScriptRoot 'Weltkarte/Kartenfenster.ps1')
. (Join-Path $PSScriptRoot 'Weltkarte/Navigation.ps1')
. (Join-Path $PSScriptRoot 'Handbuch/HandbuchDaten.ps1')
. (Join-Path $PSScriptRoot 'Handbuch/HandbuchNavigation.ps1')
. (Join-Path $PSScriptRoot 'Handbuch/Handbuch.ps1')

# Die öffentliche Schnittstelle steht ausschliesslich unter FunctionsToExport
# in der gleichnamigen .psd1-Datei. Alle internen Hilfsfunktionen bleiben privat.

# Kompatibilität für ältere Funktionsaufrufe; neuer Code benutzt Verb-Noun.
Set-Alias -Name 'Say' -Value 'Write-GameMessage'
Set-Alias -Name 'Pause-Info' -Value 'Wait-GameConfirmation'
Set-Alias -Name 'Wagon-Label' -Value 'Format-WagonLabel'
Set-Alias -Name 'Wagon-EffectText' -Value 'Get-WagonEffectText'
Set-Alias -Name 'Person-ItemDescription' -Value 'Get-PersonItemDescription'

. (Join-Path $PSScriptRoot 'Archiv/Quellen.ps1')
. (Join-Path $PSScriptRoot 'Archiv/Aktenfenster.ps1')
. (Join-Path $PSScriptRoot 'Archiv/Lesemodus.ps1')
. (Join-Path $PSScriptRoot 'Archiv/Archiv.ps1')

. (Join-Path $PSScriptRoot 'Xml/Layout.ps1')

. (Join-Path $PSScriptRoot 'Xml/Szenen.ps1')

. (Join-Path $PSScriptRoot 'Weltkarte/Kacheln.ps1')

. (Join-Path $PSScriptRoot 'Weltkarte/Atlas.ps1')

. (Join-Path $PSScriptRoot 'Konsole/Optionen.ps1')
