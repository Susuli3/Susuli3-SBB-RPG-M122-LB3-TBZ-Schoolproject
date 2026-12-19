#requires -Version 5.1
<#
SBB JRPG - Game launcher (M122, PowerShell 5.1)

Starts the CLI game and loads the shared functions from SBB-JRPG-Core-Modules-Router.ps1.
Automated tests and the demonstration have been moved to SBB-JRPG-Tests.ps1.
Die Hauptdateien liegen nebeneinander. Der Unterordner Module/ ist zwingend.
SBB-JRPG-Core-Modules-Router.ps1 ist der Loader; dort liegt kein zweiter spielbarer Modus.

Examples:
    .\SBB-JRPG-Main.ps1 -Offline -NewGame
    .\SBB-JRPG-Main.ps1 -NewGame -From 'Zürich HB' -To 'Bern'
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

$ErrorActionPreference = 'Stop'
$script:From = $From
$script:To = $To
# Dot-sourcing makes the game functions available without starting a second game.
. (Join-Path $PSScriptRoot 'SBB-JRPG-Core-Modules-Router.ps1')
# Modul-Zustand gehört zum Streckenmodul, nicht zur Main.ps1.
Set-RouteEndpoints $From $To

# Save-Slot-Auswahl: Hier wird nur ein Pfad ausgewählt.
# Das Speicher-Modul verwaltet den gewählten Pfad nach Set-SaveFile.
# Rückgabe ist immer ein JSON-Pfad; mit Q beendet man das Programm.
function Select-SaveSlot {
    $saveDir = Join-Path $PSScriptRoot 'saves'
    if (-not (Test-Path $saveDir)) { New-Item -ItemType Directory -Path $saveDir -Force | Out-Null }
    $files = @(Get-ChildItem -Path $saveDir -Filter '*.json' -File | Sort-Object Name)
    while ($true) {
        Clear-ScreenSafe
        Show-Section 'SAVEFILE WÄHLEN'
        if ($files.Count -eq 0) {
            Say '    Noch keine Savefiles vorhanden.'
        }
        else {
            $saveRows = @()
            $slotNumber = 1
            foreach ($slotFile in $files) {
                $saveRows += [pscustomobject]@{
                    Taste    = '[' + $slotNumber + ']'
                    Savefile = $slotFile.BaseName
                }
                $slotNumber++
            }
            Show-Grid -Columns @('Taste', 'Savefile') -Rows $saveRows
        }
        Say ''
        Show-MenuOption 'N' 'Neuen Save-Slot anlegen'
        Show-MenuOption 'Q' 'Beenden'
        Say ''
        $pick = Read-Choice 'Auswahl'
        if ($pick -eq 'Q') { return $null }
        if ($pick -eq 'N') {
            $name = Read-Host 'Name des neuen Save-Slots'
            if (-not [string]::IsNullOrWhiteSpace($name)) {
                $safe = ($name -replace '[^a-zA-Z0-9äöüÄÖÜ _\-]', '').Trim()
                if ([string]::IsNullOrWhiteSpace($safe)) { $safe = 'save' }
                return (Join-Path $saveDir ($safe + '.json'))
            }
            continue
        }
        if ($pick -match '^\d+$') {
            $index = [int]$pick - 1
            if ($index -ge 0 -and $index -lt $files.Count) {
                return $files[$index].FullName
            }
        }
    }
}
if ([string]::IsNullOrWhiteSpace($SavePath)) {
    $selected = Select-SaveSlot
    if ($null -eq $selected) { return }
    $SavePath = $selected
}
$script:SaveFile = $SavePath
# Übergibt den gewählten Speicherpfad an das Speicher-Modul.
Set-SaveFile $SavePath

try {
    Clear-ScreenSafe
    Show-Section 'SBB JRPG - M122 (CLI-Prototyp)'
    $game = $null
    # Ohne -NewGame laden wir den gewählten Spielstand, falls vorhanden.
    if (-not $NewGame) { $game = Load-Game }
    if ($null -eq $game) {
        $route = Get-Route ([bool]$Offline)
        if ($EnemyFormation) {
            $types = @(
                $EnemyFormation.Split(',') |
                    ForEach-Object { $_.Trim() } |
                    Where-Object { $_ -in @('First','Second','Restaurant') } |
                    Select-Object -First 5
            )
            if ($types.Count -gt 0) {
                $route.Formation = $types
                $route.FormationSource = 'BENUTZER-TESTFORMATION (simuliert)'
            }
        }
        elseif (-not $Offline -and $FormationKey -and $FormationTrainNumber) {
            $route.Formation = @(Get-FormationTypes $FormationKey $FormationTrainNumber $FormationEVU)
            if (@($route.Formation).Count -gt 0) {
                $route.FormationSource = 'API (erkennbare Fahrzeugklassen, teilweise)'
            }
        }
        $game = New-Game $route
        # Auch eine neu angelegte Route soll ihre echte Datenquelle im Log zeigen.
        $routeMessage = 'Route geladen. Quelle: ' + (Get-RouteSourceLabel $game.Route) + '.'
        Add-GameLog $game $routeMessage
        Save-Game $game
    }
    Say ('Spielstand: ' + $script:SaveFile)
    # Hauptmenü-Schleife. Ein gespeicherter Kampf wird direkt fortgesetzt.
    while ($true) {
        # Nach Niederlage (auch nach Neustart) direkt ins Depot zur Reparatur.
        # Das Flag wird vor dem Depot-Aufruf zurückgesetzt und gesichert,
        # damit kein endloses automatisches Öffnen entsteht.
        if ($game.ReturnToDepot) {
            $game.ReturnToDepot = $false
            Save-Game $game
            Depot-Loop $game
            continue
        }
        if ($null -ne $game.Battle) {
            Battle-Loop $game
            continue
        }
        Clear-ScreenSafe
        Show-Section 'HAUPTMENÜ'
        Say ('    Savefile: ' + [System.IO.Path]::GetFileName($script:SaveFile))
        $progressRows = @(
            [pscustomobject]@{
                Level       = $game.Level
                Siege       = $game.Wins
                Niederlagen = $game.Losses
                Guthaben    = ('CHF {0}' -f $game.Player.Money)
            }
        )
        Show-Grid -Columns @('Level', 'Siege', 'Niederlagen', 'Guthaben') -Rows $progressRows
        if ($game.Ending) { Say ('    Letztes Ende: ' + $game.Ending) }
        Show-RecentLog $game
        Say ''
        Show-MenuOption '1' 'Nächster Kampf / Fahrt'
        Show-MenuOption '2' 'Depot / Shop'
        Show-MenuOption '3' 'Zugstatus und Strecke'
        Show-MenuOption '4' 'Savefile wechseln'
        if ($Offline) {
            Show-MenuOption '5' 'Neue Route (Offline-Modus)'
        }
        else {
            Show-MenuOption '5' 'Neue Route (API zuerst, Offline-Fallback)'
        }
        Say ''
        Show-MenuOption '0' 'Spiel beenden'
        Say ''
        $choice = Read-Choice 'Auswahl'
        switch ($choice) {
            '1' {
                # Besiegte Züge müssen erst den kostenlosen Depot-Service nutzen.
                if ([int]$game.Player.HP -le 0) {
                    Clear-ScreenSafe
                    Say 'Zug fahrunfähig. Im Depot [8] Service nutzen.'
                    Pause-Info
                    Depot-Loop $game
                }
                else {
                    if (-not $game.InRun) {
                        $game.StageIndex = 0
                        $game.InRun = $true
                        $game.Ending = ''
                    }
                    Begin-Battle $game
                    Battle-Loop $game
                }
            }
            '2' { Depot-Loop $game }
            '3' {
                Clear-ScreenSafe
                Show-Section 'ZUGSTATUS UND STRECKE'
                Show-Train $game.Player
                Show-Stage $game
                Pause-Info
            }
            '4' {
                # Aktuellen Spielstand zuerst sichern, dann erst den Slot wechseln.
                Save-Game $game
                $selected = Select-SaveSlot
                if ($selected) {
                    $script:SaveFile = $selected
                    Set-SaveFile $selected
                    $loaded = Load-Game
                    if ($loaded) {
                        $game = $loaded
                        Say 'Savefile geladen.'
                    }
                    else {
                        $route = Get-Route ([bool]$Offline)
                        $game = New-Game $route
                        Save-Game $game
                        Say 'Neues Savefile erstellt.'
                    }
                }
            }
            '5' {
                $game.Route = Get-Route ([bool]$Offline)
                $game.StageIndex = 0
                $game.InRun = $false
                $game.Ending = ''
                # Die Meldung erscheint sowohl direkt als auch nach dem nächsten
                # Bildschirmwechsel unter LETZTE MELDUNGEN.
                $routeMessage = 'Route neu geladen. Quelle: ' +
                    (Get-RouteSourceLabel $game.Route) + '.'
                Add-GameLog $game $routeMessage
                Save-Game $game
                Say $routeMessage
            }
            '0' {
                Save-Game $game
                Say 'Spiel beendet.'
                return
            }
            default { Say 'Ungültige Auswahl.' }
        }
    }
}
catch {
    Write-Host ('FEHLER: ' + $_.Exception.Message) -ForegroundColor Red
    Write-Host ('Ort: ' + $_.ScriptStackTrace) -ForegroundColor DarkGray
    exit 1
}
