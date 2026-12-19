#requires -Version 5.1
<#
Speicher.psm1 - Einfaches JSON-Speichern, alte Saves und Backups. Eigenes Modul-State für Save-Pfad.
Ein richtiges PowerShell-Modul: eigene Session-Scope und explizite Exporte.
Die .ps1-Unterdateien sind interne Kapitel und KEINE einzelnen Module.
#>

# Der gewählte Speicherpfad gehört NUR diesem Modul.
$script:SaveFile = $null

Import-Module (Join-Path $PSScriptRoot '..\Zug\Zug-Manifest.psd1') -ErrorAction Stop -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '..\Anzeige\Anzeige-Manifest.psd1') -ErrorAction Stop -DisableNameChecking

. (Join-Path $PSScriptRoot 'NeuesSpiel.ps1')
. (Join-Path $PSScriptRoot 'Speicherdateien.ps1')
. (Join-Path $PSScriptRoot 'SaveSchema.ps1')

# Nur diese Funktionen dürfen andere Module, Tests und CLI aufrufen.
Export-ModuleMember -Function @(
    'New-Game',
    'Set-SaveFile',
    'Get-SaveFile',
    'Write-SaveBackup',
    'Save-Game',
    'Load-Game',
    'Update-SaveSchema'
)
