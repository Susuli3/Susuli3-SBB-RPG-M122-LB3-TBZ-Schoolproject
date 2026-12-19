#requires -Version 5.1
<#
SBB JRPG v0.13.2 - Spieleinstieg und Navigation (PowerShell 7.6 LTS)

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
    & (Join-Path $PSScriptRoot 'Module/System/PowerShellStart.ps1') `
        -EntryPath $PSCommandPath -EntryParameters $PSBoundParameters
    exit $LASTEXITCODE
}

$ErrorActionPreference = 'Stop'
$script:OfflineMode = [bool]$Offline
$script:SelectedSavePath = ''
# Gemeinsame Initialisierung: UTF-8 und Spielmodule.
. (Join-Path $PSScriptRoot 'Module/System/Initialisierung.ps1')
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
        Show-Section (Get-GameText 'Hauptmenue.SpielstandWahlen')
        if ($files.Count -eq 0) {
            Say (Get-GameText 'Hauptmenue.NochKeineSpielstandeVorhanden')
        }
        else {
            for ($index = 0; $index -lt $files.Count; $index++) {
                Show-MenuOption ([string]($index + 1)) $files[$index].BaseName
            }
        }
        Say ''
        Show-MenuOption 'N' (Get-GameText 'Hauptmenue.NeuenSpielstandErstellen')
        Show-MenuOption 'D' (Get-GameText 'Hauptmenue.SpielstandLoschenMitBestatigung')
        Show-MenuOption '0' (Get-GameText 'Hauptmenue.ZuruckZumHauptmenu')
        Say ''
        $choice = Read-Choice (Get-GameText 'Hauptmenue.Spielstand')

        if ($choice -eq '0' -or $choice -eq 'Q') { return $null }
        if ($choice -eq 'N') {
            $name = Read-Host (Get-GameText 'Hauptmenue.NameDesNeuenSpielstandes')
            $cleanName = ([string]$name -replace '[^a-zA-Z0-9äöüÄÖÜ _\-]', '').Trim()
            if ([string]::IsNullOrWhiteSpace($cleanName)) {
                Say (Get-GameText 'Hauptmenue.DerNameDarfNichtLeerSein')
                Pause-Info
                continue
            }
            $newPath = Join-Path $saveDirectory ($cleanName + '.json')
            if (Test-Path -LiteralPath $newPath) {
                Say (Get-GameText 'Hauptmenue.EinSpielstandMitDiesemNamenExistiertBereits')
                Pause-Info
                continue
            }
            return $newPath
        }
        if ($choice -eq 'D') {
            if ($files.Count -eq 0) { continue }
            $number = Read-Choice (Get-GameText 'Hauptmenue.NummerDesZuLoschendenSpielstandes')
            if ($number -notmatch '^\d+$') { continue }
            $index = [int]$number - 1
            if ($index -lt 0 -or $index -ge $files.Count) { continue }
            $target = $files[$index]
            Say ((Get-GameText 'Hauptmenue.Ausgewahlt') + $target.Name)
            $confirmation = Read-Choice (Get-GameText 'Hauptmenue.EndgultigLoschenJaNein')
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
    Add-GameLog $newGame ((Get-GameText 'Hauptmenue.RouteGeladenQuelle') + (Get-RouteSourceLabel $route) + '.')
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
            throw ((Get-GameText 'Hauptmenue.SpielstandKonnteNichtGeladenWerden') + $Path +
                (Get-GameText 'Hauptmenue.VorhandeneDateienUndBackupsWurdenNichtUberschrieben'))
        }
    }
    return (New-ConfiguredGame)
}

function Show-Settings {
    while ($true) {
        Clear-ScreenSafe
        Show-Section (Get-GameText 'Hauptmenue.Einstellungen')
        $routeMode = if ($script:OfflineMode) { (Get-GameText 'Hauptmenue.OfflineErzwingen') } else { (Get-GameText 'Hauptmenue.ApiZuerstOfflineFallback') }
        Say ((Get-GameText 'Hauptmenue.Streckenquelle') + $routeMode)
        Say (Get-GameText 'Hauptmenue.DarstellungNativeKonsoleWpfNochNichtEingebaut')
        Say ''
        Show-MenuOption '1' (Get-GameText 'Hauptmenue.StreckenquelleUmschaltenGiltFurNeuGeladeneRouten')
        $animationStatus = if ($env:SBB_JRPG_ANIMATIONS -eq '0') { (Get-GameText 'Hauptmenue.AnimationAus') } else { (Get-GameText 'Hauptmenue.EinFallsKonsoleGeeignet') }
        Show-MenuOption '2' ((Get-GameText 'Hauptmenue.KurzeAnimationen') + $animationStatus)
        Show-MenuOption 'H' (Get-GameText 'Hauptmenue.Hilfe')
        Show-MenuOption '0' (Get-GameText 'Hauptmenue.ZuruckZumHauptmenu')
        $choice = Read-Choice (Get-GameText 'Hauptmenue.Einstellungen2')
        switch ($choice) {
            '1' { $script:OfflineMode = -not $script:OfflineMode }
            '2' {
                if ($env:SBB_JRPG_ANIMATIONS -eq '0') { $env:SBB_JRPG_ANIMATIONS = '1' }
                else { $env:SBB_JRPG_ANIMATIONS = '0' }
            }
            'H' { Show-GameHelp 'Settings' }
            '0' { return }
            default { Say (Get-GameText 'Hauptmenue.UngultigeEingabe'); Pause-Info }
        }
    }
}

function Journey-Loop($Game) {
    while ($true) {
        Clear-ScreenSafe
        Show-Section (Get-GameText 'Hauptmenue.FahrtenUndKampfe')
        Show-DepotTrainSummary $Game.Player
        Show-Stage $Game
        Say ''
        Show-MenuOption '1' (Get-GameText 'Hauptmenue.AktuelleStreckeNachstenKampfBeginnenFortsetzen')
        Show-MenuOption '2' (Get-GameText 'Hauptmenue.ZufallsfahrtStreckeNeuLadenApiZuerstOffline')
        Show-MenuOption '3' (Get-GameText 'Hauptmenue.OfflineTeststreckeLaden')
        Show-MenuOption '4' (Get-GameText 'Hauptmenue.FahrplanMitAllenHaltenAnzeigen')
        Show-MenuOption '5' ((Get-GameText 'Hauptmenue.RegionalerFortschritt') + $Game.Region)
        Show-MenuOption '6' (Get-GameText 'Hauptmenue.BosszugAufAktuellerStreckeHerausfordern')
        Show-MenuOption 'H' (Get-GameText 'Hauptmenue.SpielhandbuchFahrten')
        Show-MenuOption '0' (Get-GameText 'Hauptmenue.ZuruckZumDepot')
        Say ''
        $choice = Read-Choice (Get-GameText 'Hauptmenue.Fahrt')
        switch ($choice) {
            '1' {
                if ($Game.Player.HP -le 0 -or
                    @($Game.Player.Wagons | Where-Object { -not $_.Derailed -and
                        $_.Kind -in @('First', 'Second') }).Count -eq 0) {
                    Say (Get-GameText 'Hauptmenue.DerZugIstFahrunfahigZuerstDenDepot')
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
                $message = (Get-GameText 'Hauptmenue.RouteNeuGeladenQuelle') + (Get-RouteSourceLabel $Game.Route) + '.'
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
                Add-GameLog $Game (Get-GameText 'Hauptmenue.OfflineTeststreckeGeladen')
                Save-Game $Game
                Say (Get-GameText 'Hauptmenue.OfflineTeststreckeGeladen')
                Pause-Info
            }
            '4' {
                Clear-ScreenSafe
                Show-Section (Get-GameText 'Hauptmenue.Fahrplan')
                Show-JourneyStopList $Game.Route
                Pause-Info
            }
            '5' {
                do {
                    Clear-ScreenSafe
                    Show-Section (Get-GameText 'Hauptmenue.RegionenFreischaltungen')
                    $regions = @(Get-RegionCatalog)
                    for ($i=0; $i -lt $regions.Count; $i++) {
                        $region = $regions[$i]
                        Show-MenuOption ([string]($i+1)) (
                            (Get-GameText 'Hauptmenue.0AbStufe1Ruf2') -f $region.Name,
                            $region.MinimumLevel, $region.MinimumReputation
                        )
                    }
                    Say (Get-GameText 'Hauptmenue.NeueRegionenBenotigenStufeReputationUndDen')
                    Say (Get-GameText 'Hauptmenue.DieAuswahlVerandertZunachstNurRegionaleBegegnungen')
                    Say (Get-GameText 'Hauptmenue.EineGeografischeWeltkarteWirdSpaterEingebaut')
                    Show-MenuOption 'H' (Get-GameText 'Hauptmenue.Spielhandbuch')
                    $answer = Read-Choice (Get-GameText 'Hauptmenue.RegionWahlen')
                    if ($answer -eq 'H') { Show-GameHelp 'Regionen' }
                } while ($answer -eq 'H')
                $index = -1
                if ($answer -match '^\d+$') { $index = [int]$answer - 1 }
                if ($index -ge 0 -and $index -lt $regions.Count -and
                    (Select-GameRegion $Game $regions[$index].Id)) {
                    Say ((Get-GameText 'Hauptmenue.RegionFreigeschaltet') + $Game.Region)
                    Save-Game $Game
                }
                else { Say (Get-GameText 'Hauptmenue.RegionNochGesperrtOderUngultigeEingabe') }
                Pause-Info
            }
            '6' {
                if (-not (Get-BossUnlocked $Game)) {
                    Say (Get-GameText 'Hauptmenue.BosszugErstAbStufe2UndMindestens')
                    Pause-Info
                    continue
                }
                if ($null -ne $Game.Battle) {
                    Say (Get-GameText 'Hauptmenue.LaufendenKampfZuerstAbschliessen')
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
            default { Say (Get-GameText 'Hauptmenue.UngultigeEingabe'); Pause-Info }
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
        Show-Section (Get-GameText 'Hauptmenue.SbbJrpgHauptmenu')
        Say ''
        Show-MenuOption '1' (Get-GameText 'Hauptmenue.SpielStarten')
        Show-MenuOption '2' (Get-GameText 'Hauptmenue.Einstellungen3')
        Show-MenuOption 'H' (Get-GameText 'Hauptmenue.Spielhandbuch')
        Show-MenuOption '0' (Get-GameText 'Hauptmenue.SpielBeenden')
        Say ''
        $choice = Read-Choice (Get-GameText 'Hauptmenue.Hauptmenu')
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
            default { Say (Get-GameText 'Hauptmenue.UngultigeEingabe'); Pause-Info }
        }
    }
}
catch {
    Write-Host ((Get-GameText 'Hauptmenue.Fehler') + $_.Exception.Message) -ForegroundColor Red
    Write-Host ((Get-GameText 'Hauptmenue.Ort') + $_.ScriptStackTrace) -ForegroundColor DarkGray
    exit 1
}
