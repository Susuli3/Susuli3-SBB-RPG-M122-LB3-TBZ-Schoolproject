#requires -Version 7.6
# Neue Spiele und gespeicherte Spiele öffnen; Formation konfigurieren.

# Alle neuen Verbindungen (auch beim Wechsel) verwenden denselben Adapter.
# Nur die abstrahierte Wagenliste wird gespeichert, niemals ein API-Schluessel.
function Add-ConfiguredFormation($Route) {
    if ($EnemyFormation) {
        $formationWagonTypes = @($EnemyFormation.Split(',') |
            ForEach-Object { $_.Trim() } |
            Where-Object { $_ -in @('First', 'Second', 'Restaurant') } |
            Select-Object -First 5)
        if ($formationWagonTypes.Count -gt 0) {
            $Route.Formation = $formationWagonTypes
            $Route.FormationSource = 'BENUTZER-TESTFORMATION (simuliert)'
        }
    }
    elseif (-not $script:OfflineMode -and $script:Prefs.Formation -ne 'Simuliert' -and $FormationKey -and $FormationTrainNumber) {
        $formationWagonTypes = @(Get-FormationTypes $FormationKey $FormationTrainNumber `
            $FormationEVU ([string]$Route.OperationDate))
        if ($formationWagonTypes.Count -gt 0) {
            $Route.Formation = $formationWagonTypes
            $Route.FormationSource = 'API (Wagenklassen und Reihenfolge; abstrahiert)'
        }
    }
    return $Route
}

function New-ConfiguredGame {
    $route = Add-ConfiguredFormation (Get-Route ([bool]$script:OfflineMode))
    $newGame = New-Game $route
    Add-GameLog $newGame ((Get-GameText 'Hauptmenue.RouteGeladenQuelle') + (Get-RouteSourceLabel $route) + '.')
    Save-Game $newGame
    return $newGame
}

# Ein beschädigter bestehender Save darf nicht durch ein neues Spiel ersetzt werden. Erst Hauptdatei und Sicherungen prüfen.
function Open-SaveSlot([string]$Path, [bool]$ForceNew = $false) {
    $script:SelectedSavePath = $Path
    Set-SaveFile $Path
    $loaded = $null
    if (-not $ForceNew) { $loaded = Load-Game }
    if ($null -ne $loaded) {
        Save-LastSlot $Path
        return $loaded
    }

    # Ein beschädigter Spielstand darf nicht unbemerkt als neues Spiel
    # überschrieben werden. Bestehende Sicherungen bleiben unangetastet.
    if (-not $ForceNew) {
        $backupDirectory = Join-Path (Split-Path -Parent $Path) 'backups'
        $name = [System.IO.Path]::GetFileNameWithoutExtension($Path)
        $hasExistingBackup = $false
        for ($backupNumber = 1; $backupNumber -le 10; $backupNumber++) {
            $backupPath = Join-Path $backupDirectory (
                $name + '.backup' + $backupNumber + '.json'
            )
            if (Test-Path -LiteralPath $backupPath -PathType Leaf) {
                $hasExistingBackup = $true
                break
            }
        }
        if ((Test-Path -LiteralPath $Path -PathType Leaf) -or $hasExistingBackup) {
            throw ((Get-GameText 'Hauptmenue.SpielstandKonnteNichtGeladenWerden') + $Path +
                (Get-GameText 'Hauptmenue.VorhandeneDateienUndBackupsWurdenNichtUberschrieben'))
        }
    }
    $new = New-ConfiguredGame
    Save-LastSlot $Path
    return $new
}

function Save-LastSlot([string]$Path) {
    if ($script:Prefs.LastSlot -eq 'Ein') {
        $script:Prefs.LastFile = [IO.Path]::GetFileName($Path)
        Save-JrpgPreferences
    }
}
