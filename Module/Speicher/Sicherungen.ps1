#requires -Version 7.6
# Rotation der Spielstandsicherungen.

# Write-SaveBackup: Behält die vorherigen Save-Versionen.
# Achtung: Das aktuelle Save wird VOR dem Überschreiben als backup1 kopiert;
# die bisherige backup1-Version verschiebt sich nach backup2, usw.
function Write-SaveBackup([string]$Path) {
    if (-not (Test-Path $Path)) { return }
    $backupDirectory = Join-Path (Split-Path -Parent $Path) 'backups'
    if (-not (Test-Path $backupDirectory)) { New-Item -ItemType Directory -Path $backupDirectory -Force | Out-Null }
    $saveBaseName = [System.IO.Path]::GetFileNameWithoutExtension($Path)
    $fileExtension = [System.IO.Path]::GetExtension($Path)
    # Ausserhalb der gewählten Rotation bleiben frühere Kopien unangetastet.
    $limit = [int]$script:Prefs.Backups
    for ($backupNumber = $limit; $backupNumber -ge 1; $backupNumber--) {
        $sourceBackupPath = Join-Path $backupDirectory ($saveBaseName + '.backup' + $backupNumber + $fileExtension)
        if (Test-Path $sourceBackupPath) {
            if ($backupNumber -eq $limit) { Remove-Item $sourceBackupPath -Force }
            else {
                Copy-Item $sourceBackupPath (Join-Path $backupDirectory ($saveBaseName + '.backup' + ($backupNumber + 1) + $fileExtension)) -Force
            }
        }
    }
    Copy-Item $Path (Join-Path $backupDirectory ($saveBaseName + '.backup1' + $fileExtension)) -Force
}
