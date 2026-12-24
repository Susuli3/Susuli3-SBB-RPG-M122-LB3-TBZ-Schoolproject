#requires -Version 5.1
<#
SBB JRPG v0.25 - Spieleinstieg und Navigation (PowerShell 7.6 LTS)

Der Titelbildschirm ist nur ausserhalb eines laufenden Spielstandes sichtbar.
Nach der Spielstandwahl befindet sich der Spieler im Depot. Dort sind Zug,
Builder, Shop, Service, Inventar und die Fahrten verfuegbar.

Der CLI-Kampf und das bestehende Streckensystem bleiben unveraendert erreichbar.
Die Weltkarte im Fahrtenmenue plant Offline-Fahrten mit echten Spielzuegen.
Im laufenden Kartenkampf zeigt das Pausenmenue den Fahrtverlauf.

Beispiele:
  .\SBB-JRPG-Main.ps1
  .\SBB-JRPG-Main.ps1 -Pruefen
  .\SBB-JRPG-Main.ps1 -Offline -NewGame
  .\SBB-JRPG-Main.ps1 -Offline -SavePath '.\saves\Test.json'
#>
[CmdletBinding()]
param(
    [switch]$Pruefen,
    [switch]$Offline,
    [switch]$Windowed,
    [ValidateSet('Automatisch','PowerShell','Avalonia')]
    [string]$Renderer,
    [switch]$NewGame,
    [string]$From = 'Zürich HB',
    [string]$To = 'Bern',
    [string]$SavePath = '',
    [string]$FormationKey = $env:ODP_API_KEY,
    [string]$FormationTrainNumber = '',
    [string]$EnemyFormation = '',
    [string]$FormationEVU = 'SBBP'
)

# Die Prüfung steht im signierten Einstieg. Vor ihrem Abschluss werden keine
# Dateien aus dem Spiel ausgeführt, auch nicht die Brücke zu PowerShell 7.
function Test-JrpgPackage([string]$root, [string]$pin) {
    Write-Host 'SBB JRPG   |   Spieldateien werden geprüft …'
    $path = Join-Path $root 'Module/System/Paket.p7m'
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw 'Das signierte Dateiverzeichnis fehlt.' }
    if ($PSVersionTable.PSEdition -eq 'Desktop') { Add-Type -AssemblyName System.Security }
    $packet = [System.Security.Cryptography.Pkcs.SignedCms]::new()
    $packet.Decode([IO.File]::ReadAllBytes($path))
    $packet.CheckSignature($true)
    if ($packet.SignerInfos.Count -ne 1) { throw 'Genau eine Paketsignatur ist erforderlich.' }
    # Auch Windows PowerShell 5.1 muss vor dem Laden der Startbrücke prüfen können.
    $sha = [Security.Cryptography.SHA256]::Create()
    try { $fingerprint = [BitConverter]::ToString($sha.ComputeHash($packet.SignerInfos[0].Certificate.RawData)).Replace('-', '') }
    finally { $sha.Dispose() }
    if ($fingerprint -cne $pin) {
        throw 'Das Paket stammt nicht vom erwarteten Herausgeber.'
    }

    # Die signierte Liste schützt neben den Skripten auch DLLs, Bilder und Daten.
    $text = [Text.Encoding]::UTF8.GetString($packet.ContentInfo.Content)
    $expected = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($line in $text.Split([char]10)) {
        if ($line -cnotmatch '^([A-F0-9]{64})  (.+)$') { throw 'Ungültiger Eintrag im Paketverzeichnis.' }
        $hash = $Matches[1]
        $name = $Matches[2]
        if ($name -match '(^/|\\|:|(^|/)\.\.?(?:/|$))' -or -not $expected.Add($name)) {
            throw "Ungültiger Dateiname im Paket – $name"
        }
        $file = Join-Path $root $name
        if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "Datei fehlt – $name" }
        if ((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $hash) {
            throw "Datei wurde verändert – $name"
        }
    }
    foreach ($required in 'SBB-JRPG-Main.ps1','Module/System/PowerShellStart.ps1','Module/System/Initialisierung.ps1') {
        if (-not $expected.Contains($required)) { throw "Unvollständiges Paket – $required" }
    }
    # Eigene Spielstände und zusätzliche Fahrpläne dürfen neben dem Paket liegen.
    # Unerwarteter Programmcode kann dagegen die Modul- oder DLL-Suche verändern.
    foreach ($file in Get-ChildItem -LiteralPath $root -File -Force -Recurse) {
        $name = $file.FullName.Substring($root.Length + 1).Replace('\','/')
        if ($expected.Contains($name)) { continue }
        if ($name -match '\.(ps1|psm1|psd1|ps1xml|dll|exe|com|bat|cmd|dylib|so(\.\d+)*|config|deps\.json|runtimeconfig\.json)$') {
            throw "Zusätzliche Programmdatei – $name"
        }
    }
    return $expected.Count
}

$ErrorActionPreference = 'Stop'
# In der Release-Kopie setzt der Signierjob den öffentlichen SHA-256-Wert ein.
$packagePin = ''
if ($packagePin) {
    try {
        $checkedFiles = Test-JrpgPackage $PSScriptRoot $packagePin
        if ($Pruefen) {
            Write-Host "$checkedFiles Dateien erfolgreich geprüft." -ForegroundColor Green
            return
        }
    } catch {
        Write-Host "Start gestoppt. $($_.Exception.Message)" -ForegroundColor Red
        Write-Host 'Entpacke den offiziellen Download erneut in einen leeren Ordner. Behalte deine Spielstände.'
        exit 1
    }
} elseif ($Pruefen -or (Test-Path -LiteralPath (Join-Path $PSScriptRoot 'Module/System/Paket.p7m'))) {
    throw 'Dieser Quellcode-Einstieg gehört zu keinem signierten Spielpaket. Verwende die vollständige Ausgabe aus Releases.'
}

# Der Einstieg bleibt absichtlich mit Windows PowerShell 5.1 parsbar.
# Erst nach dem Laufzeitwechsel werden die PowerShell-7-Module geladen.
$version = $PSVersionTable.PSVersion
if ($version.Major -lt 7 -or ($version.Major -eq 7 -and $version.Minor -lt 6)) {
    & (Join-Path $PSScriptRoot 'Module/System/PowerShellStart.ps1') `
        -EntryPath $PSCommandPath -EntryParameters $PSBoundParameters
    exit $LASTEXITCODE
}

Import-Module (Join-Path $PSScriptRoot 'Module/Einstellungen/Einstellungen.psd1') -ErrorAction Stop
$script:DisplaySession = Initialize-JrpgPreferences
$script:Prefs = $script:DisplaySession.Options
$script:ForceOffline = [bool]$Offline
$script:OfflineMode = $script:ForceOffline -or $script:Prefs.Source -eq 'Offline'
if (-not $Renderer) { $Renderer = $script:Prefs.Renderer }

# Die Startbrücke von Windows PowerShell 5.1 darf nach dem Fensterstart
# zurückkehren. Nur Windows und normale interaktive Spielstarts verwenden sie.
$windowHandoff = $env:SBB_JRPG_WINDOW_HANDOFF
if ($windowHandoff) {
    Remove-Item Env:SBB_JRPG_WINDOW_HANDOFF
    if ($windowHandoff -cnotmatch '^SBB-JRPG-[0-9a-f]{32}$' -or
        -not [Console]::IsInputRedirected -or -not [Console]::IsOutputRedirected) {
        throw 'Ungültige Startübergabe.'
    }
}
. (Join-Path $PSScriptRoot 'Module/System/VollbildStart.ps1')
if ($IsWindows -and -not $windowHandoff -and $Renderer -ne 'PowerShell' -and
    $Host.Name -eq 'ConsoleHost' -and -not [Console]::IsInputRedirected -and
    -not [Console]::IsOutputRedirected -and
    (Test-Path -LiteralPath (Join-Path $PSScriptRoot 'Module/Anzeige/Fenster/Laufzeit/Avalonia/Alpenfenster.dll'))) {
    $startup = Start-JrpgWindowSession -EntryPath $PSCommandPath -EntryParameters $PSBoundParameters
    if ($startup -eq 'Fenster') { return }
    if ($startup -eq 'Terminal') {
        # Bei einem Fehler bleibt genau das ursprüngliche Terminal bedienbar.
        $Renderer = 'PowerShell'
        $Windowed = $true
        $script:DisplaySession.Notice = 'Terminal aktiv · Das Alpenfenster konnte nicht starten.'
    }
}

try {
    Start-JrpgDisplay $Renderer ([bool]$Windowed)
    if ($windowHandoff -and $script:DisplaySession.Active -ne 'Avalonia') { return }
    if ($Renderer -eq 'PowerShell' -and -not $Windowed) {
        if (Start-GameFullscreen -EntryPath $PSCommandPath -EntryParameters $PSBoundParameters) { return }
    }
    Write-JrpgDiagnostic 'Spielstart'
    $script:SelectedSavePath = ''
    $script:GameProjectRoot = $PSScriptRoot
    # Gemeinsame Initialisierung: UTF-8 und Spielmodule.
    . (Join-Path $PSScriptRoot 'Module/System/Initialisierung.ps1')
    Set-RouteEndpoints $From $To
    
    # Interne Spielabläufe im selben Skript-Scope laden.
    . (Join-Path $PSScriptRoot 'Module/System/Spielstart/SpielstandAuswahl.ps1')
    . (Join-Path $PSScriptRoot 'Module/System/Spielstart/SpielstandStart.ps1')
    . (Join-Path $PSScriptRoot 'Module/System/Spielstart/Einstellungen.ps1')
    . (Join-Path $PSScriptRoot 'Module/System/Spielstart/Weltkarte.ps1')
    . (Join-Path $PSScriptRoot 'Module/System/Spielstart/FahrtenMenue.ps1')
    . (Join-Path $PSScriptRoot 'Module/System/Spielstart/SpielSchleife.ps1')
    # Erst nach dem BEREIT-Signal von Avalonia und allen Modulimporten übergeben.
    if ($windowHandoff) { Confirm-JrpgWindowSession $windowHandoff }
    # Ein expliziter SavePath bleibt als praktischer Direktstart fuer Tests erhalten.
    # Ohne SavePath beginnt der Spieler im richtigen Titelbildschirm.
    if (-not [string]::IsNullOrWhiteSpace($SavePath)) {
        $game = Open-SaveSlot $SavePath ([bool]$NewGame)
        Start-GameSession $game
        return
    }

    while ($true) {
        Clear-ScreenSafe
        Show-GameTitleScreen ([ordered]@{
            '1' = (Get-GameText 'Hauptmenue.SpielStarten')
            '2' = (Get-GameText 'Hauptmenue.Einstellungen3')
            'H' = (Get-GameText 'Hauptmenue.Spielhandbuch')
            '0' = (Get-GameText 'Hauptmenue.SpielBeenden')
        })
        Write-GameMessage ''
        if ($script:DisplaySession.Notice) { Write-GameMessage $script:DisplaySession.Notice }
        $choice = Read-Choice (Get-GameText 'Hauptmenue.Hauptmenu') -AllowArchive
        switch ($choice) {
            'ARCHIVE' { Show-DeveloperArchive }
            '1' {
                $selectedPath = Select-SaveSlot
                if ($selectedPath) {
                    $game = Open-SaveSlot $selectedPath ([bool]$NewGame)
                    Start-GameSession $game
                    $NewGame = $false
                }
            }
            '2' { Show-Settings }
            'H' { Show-GameHelp 'Start' }
            '0' {
                # Escape und die Menüoption Beenden verwenden dieselbe sichere Abfrage.
                if ($script:Prefs.Exit -eq 'Aus') { return }
                Clear-ScreenSafe
                Show-Section (Get-GameText 'Hauptmenue.SpielBeenden')
                $exitOptions = [ordered]@{
                    '0' = (Get-GameText 'Hauptmenue.BeendenAbbrechen')
                    'JA' = (Get-GameText 'Hauptmenue.BeendenBestaetigen')
                }
                $exitChoice = Read-MenuSelection -Options $exitOptions `
                    -Prompt (Get-GameText 'Hauptmenue.BeendenWarnung') `
                    -CancelKey '0' -InitialIndex 0
                if ($exitChoice -eq 'JA') { return }
                # Abbrechen, Escape und ungültige Eingaben führen zurück zum Titel.
            }
            default { Write-GameMessage (Get-GameText 'Hauptmenue.UngultigeEingabe'); Wait-GameConfirmation }
        }
    }
}
catch [OperationCanceledException] { return }
catch {
    Write-JrpgDiagnostic $_.Exception.GetType().Name
    Write-Host ('Fehler · ' + $_.Exception.Message) -ForegroundColor Red
    Write-Host $_.ScriptStackTrace -ForegroundColor DarkGray
    exit 1
}
finally { Stop-JrpgDisplay }
