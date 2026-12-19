#requires -Version 5.1
<#
Speicherdateien.ps1 - Speichern und Laden
Verwaltet den Save-Pfad, JSON-Dateien und drei Sicherungsstufen.

Diese Implementierungsdatei wird von Speicher.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Modul-Konfiguration: Der Launcher übergibt den ausgewählten JSON-Pfad.
function Set-SaveFile([string]$Path) {
    if ([string]::IsNullOrWhiteSpace($Path)) {
        throw 'Save-Pfad darf nicht leer sein.'
    }
    $script:SaveFile = [System.IO.Path]::GetFullPath($Path)
}


# Gibt den in diesem Modul gespeicherten Pfad zurück.
function Get-SaveFile { return $script:SaveFile }


# Write-SaveBackup: Behält die drei vorherigen Save-Versionen.
# Achtung: Das aktuelle Save wird VOR dem Überschreiben als backup1 kopiert;
# die bisherige backup1-Version verschiebt sich nach backup2, usw.
function Write-SaveBackup([string]$Path) {
    if (-not (Test-Path $Path)) { return }
    $backupDir = Join-Path (Split-Path -Parent $Path) 'backups'
    if (-not (Test-Path $backupDir)) { New-Item -ItemType Directory -Path $backupDir -Force | Out-Null }
    $base = [System.IO.Path]::GetFileNameWithoutExtension($Path)
    $ext = [System.IO.Path]::GetExtension($Path)
    # backup3 wird entfernt, backup2 -> backup3, backup1 -> backup2.
    for ($i = 3; $i -ge 1; $i--) {
        $src = Join-Path $backupDir ($base + '.backup' + $i + $ext)
        if (Test-Path $src) {
            if ($i -eq 3) { Remove-Item $src -Force }
            else {
                Copy-Item $src (Join-Path $backupDir ($base + '.backup' + ($i + 1) + $ext)) -Force
            }
        }
    }
    Copy-Item $Path (Join-Path $backupDir ($base + '.backup1' + $ext)) -Force
}


# Save-Game: Schreibt den gesamten Zustand in die gewählte JSON-Datei und sichert die Vorgängerversion.
function Save-Game($Game) {
    if ([string]::IsNullOrWhiteSpace($script:SaveFile)) {
        throw 'Save-Pfad fehlt. Zuerst Set-SaveFile aufrufen.'
    }
    $folder = Split-Path -Parent $script:SaveFile
    if ($folder -and -not (Test-Path $folder)) { New-Item -ItemType Directory -Path $folder -Force | Out-Null }
    if (Test-Path $script:SaveFile) { Write-SaveBackup $script:SaveFile }
    # Tiefe 24 stellt sicher, dass geschachtelte Wagen und Kampfobjekte im Save landen.
    $content = ConvertTo-Json -InputObject $Game -Depth 24
    [System.IO.File]::WriteAllText($script:SaveFile, $content, (New-Object System.Text.UTF8Encoding($false)))
}


# Load-Game: Lädt JSON und prüft, ob eine bekannte Save-Version mit Zug und Route vorliegt.
function Load-Game {
    if ([string]::IsNullOrWhiteSpace($script:SaveFile)) {
        throw 'Save-Pfad fehlt. Zuerst Set-SaveFile aufrufen.'
    }
    if (-not (Test-Path $script:SaveFile)) { return $null }
    try {
        $loaded = Get-Content -Path $script:SaveFile -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($loaded.Version -ne 1 -or $null -eq $loaded.Player -or $null -eq $loaded.Route) {
            throw 'Falsches Saveformat'
        }
        [void](Update-SaveSchema $loaded)
        return $loaded
    }
    catch {
        Say ('Savefile konnte nicht gelesen werden: ' + $_.Exception.Message)
        return $null
    }
}
