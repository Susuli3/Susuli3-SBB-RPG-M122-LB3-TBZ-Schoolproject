#requires -Version 7.6
<#
Speicherdateien.ps1 - Speichern und Laden
Verwaltet den Save-Pfad, JSON-Dateien und drei Sicherungsstufen.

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


# Test-SaveGameStructure: Prueft nur das notwendige Schema, nicht die Balance.
# Auch alte Saves aus Version 1 bleiben gueltig, obwohl neue Felder fehlen koennen.
function Test-SaveGameStructure($Game) {
    if ($null -eq $Game -or $Game.Version -ne 1) {
        throw (Get-GameText 'Speicherdateien.UnbekannteOderFehlendeSaveVersion')
    }
    if ($null -eq $Game.Player -or $null -eq $Game.Route) {
        throw (Get-GameText 'Speicherdateien.SpielerOderStreckeFehlenImSpielstand')
    }
    if ($null -eq $Game.Player.PSObject.Properties['Wagons'] -or
        $null -eq $Game.Route.PSObject.Properties['Stages']) {
        throw (Get-GameText 'Speicherdateien.WagenlisteOderStreckenabschnitteFehlenImSpielstand')
    }
    if ($null -eq $Game.Player.PSObject.Properties['HP'] -or
        $null -eq $Game.Player.PSObject.Properties['Money']) {
        throw (Get-GameText 'Speicherdateien.WichtigeZugwerteFehlenImSpielstand')
    }
    if ($null -ne $Game.Battle -and $null -eq $Game.Battle.Enemy) {
        throw (Get-GameText 'Speicherdateien.DerGespeicherteKampfHatKeinenGegner')
    }
    return $true
}


# Read-SaveGameFile: Liest eine JSON-Datei und prueft die Struktur.
# Gibt das Originalobjekt zurueck; fehlende neuere Eigenschaften werden ergaenzt.
function Read-SaveGameFile([string]$Path) {
    $content = Get-Content -LiteralPath $Path -Raw -Encoding UTF8 -ErrorAction Stop
    $game = ConvertFrom-Json -InputObject $content -DateKind String -ErrorAction Stop
    [void](Test-SaveGameStructure $game)
    [void](Update-SaveSchema $game)
    return $game
}


# Save-Game: Schreibt zuerst eine vollstaendige JSON-Datei im selben Ordner.
# Erst nachdem sie erfolgreich geschrieben UND gelesen wurde, ersetzt sie
# die Hauptdatei. Ein Abbruch waehrend des Schreibens laesst den alten Save stehen.
function Save-Game($Game) {
    if ([string]::IsNullOrWhiteSpace($script:SaveFile)) {
        throw (Get-GameText 'Speicherdateien.SavePfadFehltZuerstSetSavefileAufrufen')
    }

    $folder = Split-Path -Parent $script:SaveFile
    if ($folder -and -not (Test-Path -LiteralPath $folder)) {
        New-Item -ItemType Directory -Path $folder -Force | Out-Null
    }

    # Die bisherige JSON-Tiefe und das Dateiformat bleiben unveraendert.
    $content = ConvertTo-Json -InputObject $Game -Depth 24 -ErrorAction Stop
    $converted = ConvertFrom-Json -InputObject $content -DateKind String -ErrorAction Stop
    [void](Test-SaveGameStructure $converted)

    # Eine GUID verhindert Kollisionen bei kurz aufeinanderfolgenden Autosaves.
    # Der gleiche Ordner ist fuer die atomare Dateiersetzung erforderlich.
    $tempFile = $script:SaveFile + '.' + [guid]::NewGuid().ToString('N') + '.tmp'

    # Windows-Dateiersetzung benutzt weiterhin einen eigenen Backup-Pfad.
    # Bei $null kann die PowerShell-Bindung stattdessen eine leere Zeichenkette
    # an .NET übergeben. Das führt bei wiederholtem Speichern zu einem Fehler.
    # Diese zusätzliche Sicherung wird nur für die atomare Ersetzung benutzt.
    # Die drei langfristigen Backups bleiben unter "backups" erhalten.
    $replaceBackupFile = $script:SaveFile + '.' +
        [guid]::NewGuid().ToString('N') + '.previous'

    try {
        [System.IO.File]::WriteAllText(
            $tempFile,
            $content,
            (New-Object System.Text.UTF8Encoding($false))
        )

        # Gegen unvollstaendige/ungueltige Dateien pruefen, bevor der Save
        # und seine vorhandenen Backups angeruehrt werden.
        [void](Read-SaveGameFile $tempFile)

        if (Test-Path -LiteralPath $script:SaveFile -PathType Leaf) {
            $previousSaveIsValid = $true

            try {
                [void](Read-SaveGameFile $script:SaveFile)
            }
            catch {
                $previousSaveIsValid = $false
                Write-Warning 'Beschädigter vorheriger Spielstand wird nicht als Sicherung übernommen.'
            }

            if ($previousSaveIsValid) {
                Write-SaveBackup $script:SaveFile
            }

            # NTFS/Windows: Die Ziel-Datei wird atomar ersetzt, statt direkt
            # ueberschrieben. Ein vollstaendiger Backup-Pfad vermeidet den
            # Fehler bei der Uebergabe von $null an File.Replace.
            if ($IsWindows) {
                [System.IO.File]::Replace(
                    $tempFile,
                    $script:SaveFile,
                    $replaceBackupFile
                )
            }
            else {
                # Unix: auf demselben Dateisystem durch atomisches Umbenennen
                # ersetzen. Die drei Spielstands-Backups wurden schon erstellt.
                [System.IO.File]::Move($tempFile, $script:SaveFile, $true)
            }
        }
        else {
            [System.IO.File]::Move($tempFile, $script:SaveFile)
        }
    }
    finally {
        if (Test-Path -LiteralPath $tempFile -PathType Leaf) {
            Remove-Item -LiteralPath $tempFile -Force -ErrorAction SilentlyContinue
        }

        # Dieses Austausch-Backup ist nur kurzfristig erforderlich.
        # Die eigentlichen drei Spielstand-Backups verwaltet Write-SaveBackup.
        if (Test-Path -LiteralPath $replaceBackupFile -PathType Leaf) {
            Remove-Item -LiteralPath $replaceBackupFile -Force -ErrorAction SilentlyContinue
        }
    }
}


# Load-Game: Versucht zuerst den aktuellen Spielstand, dann backup1 bis backup3.
# Ein Backup wird nur in den Speicher geladen. Erst der naechste reguläre
# Save-Game-Aufruf schreibt wieder in die Hauptdatei.
function Load-Game {
    if ([string]::IsNullOrWhiteSpace($script:SaveFile)) {
        throw (Get-GameText 'Speicherdateien.SavePfadFehltZuerstSetSavefileAufrufen')
    }

    $backupDir = Join-Path (Split-Path -Parent $script:SaveFile) 'backups'
    $baseName = [System.IO.Path]::GetFileNameWithoutExtension($script:SaveFile)
    $extension = [System.IO.Path]::GetExtension($script:SaveFile)

    $candidates = @($script:SaveFile)
    for ($number = 1; $number -le 3; $number++) {
        $backupFile = Join-Path $backupDir ($baseName + '.backup' + $number + $extension)
        $candidates += $backupFile
    }

    $foundFile = $false
    foreach ($candidate in $candidates) {
        if (-not (Test-Path -LiteralPath $candidate -PathType Leaf)) {
            continue
        }

        $foundFile = $true
        try {
            $loadedGame = Read-SaveGameFile $candidate

            if ($candidate -ne $script:SaveFile) {
                Say ((Get-GameText 'Speicherdateien.BackupGeladen') + [System.IO.Path]::GetFileName($candidate))
            }

            return $loadedGame
        }
        catch {
            Say ((Get-GameText 'Speicherdateien.SpielstandKonnteNichtGelesenWerden') +
                [System.IO.Path]::GetFileName($candidate) + ': ' + $_.Exception.Message)
        }
    }

    if (-not $foundFile) {
        return $null
    }

    # Weder Hauptdatei noch Backups liessen sich sicher lesen.
    return $null
}
