#requires -Version 5.1
<#
SBB JRPG v0.12.1 - Spieleinstieg und Navigation (PowerShell 7.6 LTS)

Der Titelbildschirm ist nur ausserhalb eines laufenden Spielstandes sichtbar.
Nach der Spielstandwahl befindet sich der Spieler im Depot. Dort sind Zug,
Builder, Shop, Service, Inventar und die Fahrten verfuegbar.

Der CLI-Kampf und das bestehende Streckensystem bleiben unveraendert erreichbar.
Eine grafische WPF-Oberflaeche und eine frei begehbare Weltkarte sind noch
nicht Teil dieser Version.

Beispiele:
  .\SBB-JRPG-Main.ps1
  .\SBB-JRPG-Main.ps1 -Offline -NewGame
  .\SBB-JRPG-Main.ps1 -Offline -SavePath '.\saves\Test.json'
#>
[CmdletBinding()]
param(
    [switch]$Offline,
    [switch]$NewGame,
    [string]$From = 'Zürich HB',
    [string]$To = 'Bern',
    [string]$SavePath = '',
    [string]$FormationKey = $env:ODP_API_KEY,
    [string]$FormationTrainNumber = '',
    [string]$EnemyFormation = '',
    [string]$FormationEVU = 'SBBP'
)

# Der Einstieg bleibt absichtlich mit Windows PowerShell 5.1 parsbar.
# Erst nach dem Laufzeitwechsel werden die PowerShell-7-Module geladen.
$version = $PSVersionTable.PSVersion
if ($version.Major -lt 7 -or ($version.Major -eq 7 -and $version.Minor -lt 6)) {
    & (Join-Path $PSScriptRoot 'SBB-JRPG-PowerShellStart.ps1') `
        -EntryPath $PSCommandPath -EntryParameters $PSBoundParameters
    exit $LASTEXITCODE
}

# Gemeinsame UTF-8-Konfiguration fuer Spiel und Tests (plattformunabhaengiges UTF-8).
. (Join-Path $PSScriptRoot 'SBB-JRPG-KonsolenEncoding.ps1')

$ErrorActionPreference = 'Stop'
$script:OfflineMode = [bool]$Offline
$script:SelectedSavePath = ''
. (Join-Path $PSScriptRoot 'SBB-JRPG-Core-Modules-Router.ps1')
Set-RouteEndpoints $From $To

function Select-SaveSlot {
    $saveDirectory = Join-Path $PSScriptRoot 'saves'
    if (-not (Test-Path -LiteralPath $saveDirectory)) {
        New-Item -ItemType Directory -Path $saveDirectory -Force | Out-Null
    }

    while ($true) {
        # Bei jeder Wiederholung erneut einlesen: gerade geloeschte/angelegte
        # Savefiles werden sofort sichtbar.
        $files = @(Get-ChildItem -LiteralPath $saveDirectory -Filter '*.json' -File |
            Sort-Object Name)
        Clear-ScreenSafe
        Show-Section 'SPIELSTAND WÄHLEN'
        if ($files.Count -eq 0) {
            Say '    Noch keine Spielstände vorhanden.'
        }
        else {
            for ($index = 0; $index -lt $files.Count; $index++) {
                Show-MenuOption ([string]($index + 1)) $files[$index].BaseName
            }
        }
        Say ''
        Show-MenuOption 'N' 'Neuen Spielstand erstellen'
        Show-MenuOption 'D' 'Spielstand löschen (mit Bestätigung)'
        Show-MenuOption '0' 'Zurück zum Hauptmenü'
        Say ''
        $choice = Read-Choice '  Spielstand'

        if ($choice -eq '0' -or $choice -eq 'Q') { return $null }
        if ($choice -eq 'N') {
            $name = Read-Host 'Name des neuen Spielstandes'
            $cleanName = ([string]$name -replace '[^a-zA-Z0-9äöüÄÖÜ _\-]', '').Trim()
            if ([string]::IsNullOrWhiteSpace($cleanName)) {
                Say 'Der Name darf nicht leer sein.'
                Pause-Info
                continue
            }
            $newPath = Join-Path $saveDirectory ($cleanName + '.json')
            if (Test-Path -LiteralPath $newPath) {
                Say 'Ein Spielstand mit diesem Namen existiert bereits.'
                Pause-Info
                continue
            }
            return $newPath
        }
        if ($choice -eq 'D') {
            if ($files.Count -eq 0) { continue }
            $number = Read-Choice 'Nummer des zu löschenden Spielstandes'
            if ($number -notmatch '^\d+$') { continue }
            $index = [int]$number - 1
            if ($index -lt 0 -or $index -ge $files.Count) { continue }
            $target = $files[$index]
            Say ('Ausgewählt: ' + $target.Name)
            $confirmation = Read-Choice 'Endgültig löschen? (JA / NEIN)'
            if ($confirmation -ne 'JA') { continue }

            Remove-Item -LiteralPath $target.FullName -Force
            $backupDirectory = Join-Path $saveDirectory 'backups'
            if (Test-Path -LiteralPath $backupDirectory) {
                Get-ChildItem -LiteralPath $backupDirectory -File |
                    Where-Object { $_.Name -match ('^' + [regex]::Escape($target.BaseName) + '\.backup[123]\.json$') } |
                    Remove-Item -Force
            }
            continue
        }
        if ($choice -match '^\d+$') {
            $index = [int]$choice - 1
            if ($index -ge 0 -and $index -lt $files.Count) {
                return $files[$index].FullName
            }
        }
    }
}

# Alle neuen Verbindungen (auch beim Wechsel) verwenden denselben Adapter.
# Nur die abstrahierte Wagenliste wird gespeichert, niemals ein API-Schluessel.
function Add-ConfiguredFormation($Route) {
    if ($EnemyFormation) {
        $types = @($EnemyFormation.Split(',') |
            ForEach-Object { $_.Trim() } |
            Where-Object { $_ -in @('First', 'Second', 'Restaurant') } |
            Select-Object -First 5)
        if ($types.Count -gt 0) {
            $Route.Formation = $types
            $Route.FormationSource = 'BENUTZER-TESTFORMATION (simuliert)'
        }
    }
    elseif (-not $script:OfflineMode -and $FormationKey -and $FormationTrainNumber) {
        $types = @(Get-FormationTypes $FormationKey $FormationTrainNumber `
            $FormationEVU ([string]$Route.OperationDate))
        if ($types.Count -gt 0) {
            $Route.Formation = $types
            $Route.FormationSource = 'API (Wagenklassen und Reihenfolge; abstrahiert)'
        }
    }
    return $Route
}

function New-ConfiguredGame {
    $route = Add-ConfiguredFormation (Get-Route ([bool]$script:OfflineMode))
    $newGame = New-Game $route
    Add-GameLog $newGame ('Route geladen. Quelle: ' + (Get-RouteSourceLabel $route) + '.')
    Save-Game $newGame
    return $newGame
}

function Open-SaveSlot([string]$Path, [bool]$ForceNew = $false) {
    $script:SelectedSavePath = $Path
    Set-SaveFile $Path
    $loaded = $null
    if (-not $ForceNew) { $loaded = Load-Game }
    if ($null -ne $loaded) { return $loaded }

    # Ein beschädigter Spielstand darf nicht unbemerkt als neues Spiel
    # überschrieben werden. Bestehende Sicherungen bleiben unangetastet.
    if (-not $ForceNew) {
        $backupDirectory = Join-Path (Split-Path -Parent $Path) 'backups'
        $name = [System.IO.Path]::GetFileNameWithoutExtension($Path)
        $hasExistingBackup = $false
        for ($backupNumber = 1; $backupNumber -le 3; $backupNumber++) {
            $backupPath = Join-Path $backupDirectory (
                $name + '.backup' + $backupNumber + '.json'
            )
            if (Test-Path -LiteralPath $backupPath -PathType Leaf) {
                $hasExistingBackup = $true
                break
            }
        }
        if ((Test-Path -LiteralPath $Path -PathType Leaf) -or $hasExistingBackup) {
            throw ('Spielstand konnte nicht geladen werden: ' + $Path +
                '. Vorhandene Dateien und Backups wurden NICHT überschrieben.')
        }
    }
    return (New-ConfiguredGame)
}

function Show-Settings {
    while ($true) {
        Clear-ScreenSafe
        Show-Section 'EINSTELLUNGEN'
        $routeMode = if ($script:OfflineMode) { 'Offline erzwingen' } else { 'API zuerst / Offline-Fallback' }
        Say ('    Streckenquelle: ' + $routeMode)
        Say '    Darstellung: native Konsole (WPF noch nicht eingebaut)'
        Say ''
        Show-MenuOption '1' 'Streckenquelle umschalten (gilt für neu geladene Routen)'
        $animationStatus = if ($env:SBB_JRPG_ANIMATIONS -eq '0') { 'aus' } else { 'ein (falls Konsole geeignet)' }
        Show-MenuOption '2' ('Kurze Animationen: ' + $animationStatus)
        Show-MenuOption 'H' 'Hilfe'
        Show-MenuOption '0' 'Zurück zum Hauptmenü'
        $choice = Read-Choice '  Einstellungen'
        switch ($choice) {
            '1' { $script:OfflineMode = -not $script:OfflineMode }
            '2' {
                if ($env:SBB_JRPG_ANIMATIONS -eq '0') { $env:SBB_JRPG_ANIMATIONS = '1' }
                else { $env:SBB_JRPG_ANIMATIONS = '0' }
            }
            'H' { Show-GameHelp 'Start' }
            '0' { return }
            default { Say 'Ungültige Eingabe.'; Pause-Info }
        }
    }
}

function Journey-Loop($Game) {
    while ($true) {
        Clear-ScreenSafe
        Show-Section 'FAHRTEN UND KÄMPFE'
        Show-DepotTrainSummary $Game.Player
        Show-Stage $Game
        Say ''
        Show-MenuOption '1' 'Aktuelle Strecke: nächsten Kampf beginnen / fortsetzen'
        Show-MenuOption '2' 'Zufallsfahrt: Strecke neu laden (API zuerst / Offline-Fallback)'
        Show-MenuOption '3' 'Offline-Teststrecke laden'
        Show-MenuOption '4' 'Fahrplan mit allen Halten anzeigen'
        Show-MenuOption '5' ('Regionaler Fortschritt: ' + $Game.Region)
        Show-MenuOption '6' 'Bosszug auf aktueller Strecke herausfordern'
        Show-MenuOption 'H' 'Fahrten erklären'
        Show-MenuOption '0' 'Zurück zum Depot'
        Say ''
        $choice = Read-Choice '  Fahrt'
        switch ($choice) {
            '1' {
                if ($Game.Player.HP -le 0 -or
                    @($Game.Player.Wagons | Where-Object { -not $_.Derailed -and
                        $_.Kind -in @('First', 'Second') }).Count -eq 0) {
                    Say 'Der Zug ist fahrunfähig. Zuerst den Depot-Service nutzen.'
                    Pause-Info
                    return
                }
                if (-not $Game.InRun) {
                    $Game.StageIndex = 0
                    $Game.InRun = $true
                    $Game.Ending = ''
                }
                Begin-Battle $Game
                $battleResult = Battle-Loop $Game
                if ($battleResult -eq 'Q') {
                    # Spieler hat den Kampf gespeichert und verlassen.
                    return 'Q'
                }
                return
            }
            '2' {
                $Game.Route = Add-ConfiguredFormation (Get-Route ([bool]$script:OfflineMode))
                $Game.StageIndex = 0
                $Game.InRun = $false
                $Game.Ending = ''
                $message = 'Route neu geladen. Quelle: ' + (Get-RouteSourceLabel $Game.Route) + '.'
                Add-GameLog $Game $message
                Save-Game $Game
                Say $message
                Pause-Info
            }
            '3' {
                $Game.Route = Offline-Route
                $Game.StageIndex = 0
                $Game.InRun = $false
                $Game.Ending = ''
                Add-GameLog $Game 'Offline-Teststrecke geladen.'
                Save-Game $Game
                Say 'Offline-Teststrecke geladen.'
                Pause-Info
            }
            '4' {
                Clear-ScreenSafe
                Show-Section 'FAHRPLAN'
                Show-JourneyStopList $Game.Route
                Pause-Info
            }
            '5' {
                Clear-ScreenSafe
                Show-Section 'REGIONEN - FREISCHALTUNGEN'
                $regions = @(Get-RegionCatalog)
                for ($i=0; $i -lt $regions.Count; $i++) {
                    $region = $regions[$i]
                    Show-MenuOption ([string]($i+1)) (
                        '{0} (ab Stufe {1}, Ruf {2})' -f $region.Name,
                        $region.MinimumLevel, $region.MinimumReputation
                    )
                }
                Say 'Neue Regionen benötigen Stufe, Reputation und den vorherigen Regionalboss.'
                Say 'Die Auswahl verändert zunächst nur regionale Begegnungen.'
                Say 'Eine geografische Weltkarte wird später eingebaut.'
                $answer = Read-Choice '  Region wählen'
                $index = -1
                if ($answer -match '^\d+$') { $index = [int]$answer - 1 }
                if ($index -ge 0 -and $index -lt $regions.Count -and
                    (Select-GameRegion $Game $regions[$index].Id)) {
                    Say ('Region freigeschaltet: ' + $Game.Region)
                    Save-Game $Game
                }
                else { Say 'Region noch gesperrt oder ungültige Eingabe.' }
                Pause-Info
            }
            '6' {
                if (-not (Get-BossUnlocked $Game)) {
                    Say 'Bosszug erst ab Stufe 2 und mindestens 3 Siegen verfügbar.'
                    Pause-Info
                    continue
                }
                if ($null -ne $Game.Battle) {
                    Say 'Laufenden Kampf zuerst abschliessen.'
                    Pause-Info
                    continue
                }
                $Game.NextBattleBoss = $true
                if (-not $Game.InRun) {
                    $Game.InRun = $true
                    $Game.StageIndex = 0
                }
                Begin-Battle $Game
                $battleResult = Battle-Loop $Game
                if ($battleResult -eq 'Q') { return 'Q' }
                return
            }
            'H' { Show-GameHelp 'Fahrten' }
            '0' { return }
            default { Say 'Ungültige Eingabe.'; Pause-Info }
        }
    }
}

function Play-Game($Game) {
    while ($true) {
        # Ein gespeichert begonnener Kampf wird unmittelbar fortgesetzt.
        if ($null -ne $Game.Battle) {
            $battleResult = Battle-Loop $Game
            if ($battleResult -eq 'Q') { return }
            continue
        }
        if ($Game.ReturnToDepot) {
            $Game.ReturnToDepot = $false
            Save-Game $Game
        }

        $destination = Depot-Loop $Game
        switch ($destination) {
            'F' {
                $journeyResult = Journey-Loop $Game
                if ($journeyResult -eq 'Q') { return }
            }
            'S' {
                $selectedPath = Select-SaveSlot
                if ($selectedPath) {
                    $Game = Open-SaveSlot $selectedPath $false
                }
            }
            'Q' { return }
        }
    }
}

try {
    # Ein expliziter SavePath bleibt als praktischer Direktstart fuer Tests erhalten.
    # Ohne SavePath beginnt der Spieler im richtigen Titelbildschirm.
    if (-not [string]::IsNullOrWhiteSpace($SavePath)) {
        $game = Open-SaveSlot $SavePath ([bool]$NewGame)
        Play-Game $game
        return
    }

    while ($true) {
        Clear-ScreenSafe
        Show-Section 'SBB JRPG - HAUPTMENÜ'
        Say ''
        Show-MenuOption '1' 'Spiel starten'
        Show-MenuOption '2' 'Einstellungen'
        Show-MenuOption 'H' 'Spiel erklären (für Einsteiger)'
        Show-MenuOption '0' 'Spiel beenden'
        Say ''
        $choice = Read-Choice '  Hauptmenü'
        switch ($choice) {
            '1' {
                $selectedPath = Select-SaveSlot
                if ($selectedPath) {
                    $game = Open-SaveSlot $selectedPath ([bool]$NewGame)
                    Play-Game $game
                    $NewGame = $false
                }
            }
            '2' { Show-Settings }
            'H' { Show-GameHelp 'Start' }
            '0' { return }
            default { Say 'Ungültige Eingabe.'; Pause-Info }
        }
    }
}
catch {
    Write-Host ('FEHLER: ' + $_.Exception.Message) -ForegroundColor Red
    Write-Host ('Ort: ' + $_.ScriptStackTrace) -ForegroundColor DarkGray
    exit 1
}
