#requires -Version 7.6
<#
Speicher.psm1 - Einfaches JSON-Speichern, alte Saves und Backups. Eigenes Modul-State für Save-Pfad.
Ein richtiges PowerShell-Modul: eigene Session-Scope und explizite Exporte.
Die .ps1-Unterdateien sind interne Kapitel und KEINE einzelnen Module.
#>

Import-Module (Join-Path $PSScriptRoot '../Gemeinsam/Gemeinsam.psd1') -ErrorAction Stop

# Der gewählte Speicherpfad gehört NUR diesem Modul.
$script:SaveFile = $null

Import-Module (Join-Path $PSScriptRoot '../Einstellungen/Einstellungen.psd1') -ErrorAction Stop
$script:DisplaySession = Get-JrpgSession
$script:Prefs = $script:DisplaySession.Options

Import-Module (Join-Path $PSScriptRoot '../Zug/Zug.psd1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '../Anzeige/Anzeige.psd1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '../Wirtschaft/Wirtschaft.psd1') -ErrorAction Stop -DisableNameChecking

. (Join-Path $PSScriptRoot 'NeuesSpiel.ps1')
. (Join-Path $PSScriptRoot 'Speicherdateien.ps1')
. (Join-Path $PSScriptRoot 'Sicherungen.ps1')
. (Join-Path $PSScriptRoot 'SpielstandLesen.ps1')
. (Join-Path $PSScriptRoot 'SpielstandSchreiben.ps1')
. (Join-Path $PSScriptRoot 'SaveSchema.ps1')

# Die öffentliche Schnittstelle steht ausschliesslich unter FunctionsToExport
# in der gleichnamigen .psd1-Datei. Alle internen Hilfsfunktionen bleiben privat.
