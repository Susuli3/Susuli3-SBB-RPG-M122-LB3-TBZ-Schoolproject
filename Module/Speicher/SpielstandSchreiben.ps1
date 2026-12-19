#requires -Version 7.6
# Validiertes und möglichst atomares Schreiben von Spielständen.

# Save-Game: Schreibt zuerst eine vollstaendige JSON-Datei im selben Ordner.
# Erst nachdem sie erfolgreich geschrieben UND gelesen wurde, ersetzt sie
# die Hauptdatei. Ein Abbruch waehrend des Schreibens laesst den alten Save stehen.
function Save-Game {
    [CmdletBinding()]
    param ([Parameter(Mandatory)] [ValidateNotNull()] [pscustomobject] $Game)
    if ([string]::IsNullOrWhiteSpace($script:SaveFile)) {
        throw (Get-GameText 'Speicherdateien.SavePfadFehltZuerstSetSavefileAufrufen')
    }

    $saveDirectory = Split-Path -Parent $script:SaveFile
    if ($saveDirectory -and -not (Test-Path -LiteralPath $saveDirectory)) {
        New-Item -ItemType Directory -Path $saveDirectory -Force | Out-Null
    }

    # Die bisherige JSON-Tiefe und das Dateiformat bleiben unveraendert.
    $content = ConvertTo-Json -InputObject $Game -Depth 24 -ErrorAction Stop
    $converted = ConvertFrom-Json -InputObject $content -DateKind String -ErrorAction Stop
    [void](Test-SaveGameStructure $converted)

    # Eine GUID verhindert Kollisionen bei kurz aufeinanderfolgenden Autosaves.
    # Der gleiche Ordner ist fuer die atomare Dateiersetzung erforderlich.
    $temporarySaveFile = $script:SaveFile + '.' + [guid]::NewGuid().ToString('N') + '.tmp'

    # Windows-Dateiersetzung benutzt weiterhin einen eigenen Backup-Pfad.
    # Bei $null kann die PowerShell-Bindung stattdessen eine leere Zeichenkette
    # an .NET übergeben. Das führt bei wiederholtem Speichern zu einem Fehler.
    # Diese zusätzliche Sicherung wird nur für die atomare Ersetzung benutzt.
    # Die langfristigen Backups bleiben unter "backups" erhalten.
    $replacementBackupFile = $script:SaveFile + '.' +
        [guid]::NewGuid().ToString('N') + '.previous'

    try {
        [System.IO.File]::WriteAllText(
            $temporarySaveFile,
            $content,
            (New-Object System.Text.UTF8Encoding($false))
        )

        # Gegen unvollstaendige/ungueltige Dateien pruefen, bevor der Save
        # und seine vorhandenen Backups angeruehrt werden.
        [void](Read-SaveGameFile $temporarySaveFile)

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
                    $temporarySaveFile,
                    $script:SaveFile,
                    $replacementBackupFile
                )
            }
            else {
                # Unix: auf demselben Dateisystem durch atomisches Umbenennen
                # ersetzen. Die Spielstands-Backups wurden schon erstellt.
                [System.IO.File]::Move($temporarySaveFile, $script:SaveFile, $true)
            }
        }
        else {
            [System.IO.File]::Move($temporarySaveFile, $script:SaveFile)
        }
        $script:DisplaySession.LastWrite = Get-Date -Format 'HH:mm:ss'
    }
    finally {
        if (Test-Path -LiteralPath $temporarySaveFile -PathType Leaf) {
            Remove-Item -LiteralPath $temporarySaveFile -Force -ErrorAction SilentlyContinue
        }

        # Dieses Austausch-Backup ist nur kurzfristig erforderlich.
        # Die eigentlichen Spielstand-Backups verwaltet Write-SaveBackup.
        if (Test-Path -LiteralPath $replacementBackupFile -PathType Leaf) {
            Remove-Item -LiteralPath $replacementBackupFile -Force -ErrorAction SilentlyContinue
        }
    }
}
