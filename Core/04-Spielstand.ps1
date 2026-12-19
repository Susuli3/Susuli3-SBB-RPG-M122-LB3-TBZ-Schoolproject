#requires -Version 5.1
<#
SPIELSTAND, AUTOSAVE UND BACKUPS
Ein Game-Objekt wird als JSON gespeichert. Die Struktur bleibt Version 1.
Beim erneuten Speichern werden die drei letzten Vorversionen rotiert.
Die aufrufenden Menüs speichern nach relevanten Zustandsänderungen.
#>

# New-Game: Erzeugt ein neues Spiel mit Startzug, Geld, Route, Level und leeren Kämpfen.
function New-Game($Route) {
    $player = New-Train 'S-Bahn Helvetia' 'S' @((New-Wagon 'Second'), (New-Wagon 'First'), (New-Wagon 'Restaurant')) $true
    $player.Money = 120
    [pscustomobject]@{
        Version = 1; Player = $player; Route = $Route
        StageIndex = 0; InRun = $false; Battle = $null
        StationUnlocked = $false; Level = 1; XP = 0; Wins = 0; Losses = 0
        Ending = ''; EventLog = @(); EnemyEventLog = @()
        # Nach einer Niederlage ist ein einmaliger Depot-Wechsel vorgemerkt.
        ReturnToDepot = $false
    }
}

# Ensure-GameStateFields: Ergänzt neue Felder in alten Spielständen und Testobjekten.
# PSCustomObject erlaubt KEIN direktes Zuweisen einer noch unbekannten Eigenschaft.
# Deshalb verwenden wir Add-Member für rückwärtskompatible Savefiles.
function Ensure-GameStateFields($Game) {
    if ($null -eq $Game.PSObject.Properties['ReturnToDepot']) {
        $Game | Add-Member -NotePropertyName ReturnToDepot -NotePropertyValue $false
    }
    if ($null -eq $Game.PSObject.Properties['EnemyEventLog']) {
        $Game | Add-Member -NotePropertyName EnemyEventLog -NotePropertyValue @()
    }
    if ($null -eq $Game.PSObject.Properties['EventLog']) {
        $Game | Add-Member -NotePropertyName EventLog -NotePropertyValue @()
    }
}

# Write-SaveBackup: Rotiert drei vorherige JSON-Versionen, damit frühere Zustände wiederherstellbar sind.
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
            else { Copy-Item $src (Join-Path $backupDir ($base + '.backup' + ($i + 1) + $ext)) -Force }
        }
    }
    Copy-Item $Path (Join-Path $backupDir ($base + '.backup1' + $ext)) -Force
}

# Save-Game: Schreibt den gesamten Zustand in die gewählte JSON-Datei und sichert die Vorgängerversion.
function Save-Game($Game) {
    $folder = Split-Path -Parent $script:SaveFile
    if ($folder -and -not (Test-Path $folder)) { New-Item -ItemType Directory -Path $folder -Force | Out-Null }
    if (Test-Path $script:SaveFile) { Write-SaveBackup $script:SaveFile }
    # Tiefe 24 stellt sicher, dass geschachtelte Wagen und Kampfobjekte im Save landen.
    $content = ConvertTo-Json -InputObject $Game -Depth 24
    [System.IO.File]::WriteAllText($script:SaveFile, $content, (New-Object System.Text.UTF8Encoding($false)))
}

# Load-Game: Lädt JSON und prüft, ob eine bekannte Save-Version mit Zug und Route vorliegt.
function Load-Game {
    if (-not (Test-Path $script:SaveFile)) { return $null }
    try {
        $loaded = Get-Content -Path $script:SaveFile -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($loaded.Version -ne 1 -or $null -eq $loaded.Player -or $null -eq $loaded.Route) { throw 'Falsches Saveformat' }
        # Saves aus älteren PoC-Versionen enthalten diese Felder noch nicht.
        Ensure-GameStateFields $loaded
        return $loaded
    }
    catch { Say ('Savefile konnte nicht gelesen werden: ' + $_.Exception.Message); return $null }
}
