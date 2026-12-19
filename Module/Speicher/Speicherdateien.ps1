#requires -Version 7.6
<#
Speicherdateien.ps1 - Auswahl des Speicherpfads
Verwaltet den aktiven Spielstandpfad im Speicher-Modul.

Diese Implementierungsdatei wird von Speicher.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Modul-Konfiguration: Der Launcher übergibt den ausgewählten JSON-Pfad.
function Set-SaveFile([string]$Path) {
    if ([string]::IsNullOrWhiteSpace($Path)) {
        throw (Get-GameText 'Speicherdateien.SavePfadDarfNichtLeerSein')
    }
    $script:SaveFile = [System.IO.Path]::GetFullPath($Path)
}


# Gibt den in diesem Modul gespeicherten Pfad zurück.
function Get-SaveFile { return $script:SaveFile }
