#requires -Version 7.6
# Strukturprüfung, Migration und Wiederherstellung beim Laden.

# Test-SaveGameStructure: Prueft nur das notwendige Schema, nicht die Balance.
# Auch alte Saves aus Version 1 bleiben gueltig, obwohl neue Felder fehlen koennen.
# Vor dem Commit und beim Laden wird dieselbe Strukturprüfung verwendet; beschädigte Daten sollen nicht weitergegeben werden.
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
    if ($null -ne $Game.Battle -and $null -ne $Game.Battle.PSObject.Properties['Phase']) {
        if ($Game.Battle.Phase -cnotin @('RoundStart', 'AwaitingPlayer', 'EnemyPending', 'RoundEnd', 'Completed')) {
            throw 'Ungültige Kampfphase im Spielstand.'
        }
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


# Load-Game: Versucht zuerst den aktuellen Spielstand, dann backup1 bis backup10.
# Ein Backup wird nur in den Speicher geladen. Erst der naechste reguläre
# Save-Game-Aufruf schreibt wieder in die Hauptdatei.
function Load-Game {
    if ([string]::IsNullOrWhiteSpace($script:SaveFile)) {
        throw (Get-GameText 'Speicherdateien.SavePfadFehltZuerstSetSavefileAufrufen')
    }

    $backupDirectory = Join-Path (Split-Path -Parent $script:SaveFile) 'backups'
    $baseName = [System.IO.Path]::GetFileNameWithoutExtension($script:SaveFile)
    $extension = [System.IO.Path]::GetExtension($script:SaveFile)

    $candidateSavePaths = @($script:SaveFile)
    for ($backupNumber = 1; $backupNumber -le 10; $backupNumber++) {
        $backupFile = Join-Path $backupDirectory ($baseName + '.backup' + $backupNumber + $extension)
        $candidateSavePaths += $backupFile
    }

    $foundFile = $false
    foreach ($candidateSavePath in $candidateSavePaths) {
        if (-not (Test-Path -LiteralPath $candidateSavePath -PathType Leaf)) {
            continue
        }

        $foundFile = $true
        try {
            $loadedGame = Read-SaveGameFile $candidateSavePath

            if ($candidateSavePath -ne $script:SaveFile) {
                Write-GameMessage ((Get-GameText 'Speicherdateien.BackupGeladen') + [System.IO.Path]::GetFileName($candidateSavePath))
            }

            return $loadedGame
        }
        catch {
            Write-GameMessage ((Get-GameText 'Speicherdateien.SpielstandKonnteNichtGelesenWerden') +
                [System.IO.Path]::GetFileName($candidateSavePath) + ': ' + $_.Exception.Message)
        }
    }

    if (-not $foundFile) {
        return $null
    }

    # Weder Hauptdatei noch Backups liessen sich sicher lesen.
    return $null
}
