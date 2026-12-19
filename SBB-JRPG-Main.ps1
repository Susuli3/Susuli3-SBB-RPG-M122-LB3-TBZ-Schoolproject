#requires -Version 5.1
<#
SBB JRPG v0.24 - Spieleinstieg und Navigation (PowerShell 7.6 LTS)

Der Titelbildschirm ist nur ausserhalb eines laufenden Spielstandes sichtbar.
Nach der Spielstandwahl befindet sich der Spieler im Depot. Dort sind Zug,
Builder, Shop, Service, Inventar und die Fahrten verfuegbar.

Der CLI-Kampf und das bestehende Streckensystem bleiben unveraendert erreichbar.
Die Weltkarte im Fahrtenmenue plant Offline-Fahrten mit echten Spielzuegen.
Im laufenden Kartenkampf zeigt das Pausenmenue den Fahrtverlauf.

Beispiele:
  .\SBB-JRPG-Main.ps1
  .\SBB-JRPG-Main.ps1 -Offline -NewGame
  .\SBB-JRPG-Main.ps1 -Offline -SavePath '.\saves\Test.json'
#>
[CmdletBinding()]
param(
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

# Der Einstieg bleibt absichtlich mit Windows PowerShell 5.1 parsbar.
# Erst nach dem Laufzeitwechsel werden die PowerShell-7-Module geladen.
$version = $PSVersionTable.PSVersion
if ($version.Major -lt 7 -or ($version.Major -eq 7 -and $version.Minor -lt 6)) {
    & (Join-Path $PSScriptRoot 'Module/System/PowerShellStart.ps1') `
        -EntryPath $PSCommandPath -EntryParameters $PSBoundParameters
    exit $LASTEXITCODE
}

$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'Module/Einstellungen/Einstellungen.psd1') -ErrorAction Stop
$script:DisplaySession = Initialize-JrpgPreferences
$script:Prefs = $script:DisplaySession.Options
$script:ForceOffline = [bool]$Offline
$script:OfflineMode = $script:ForceOffline -or $script:Prefs.Source -eq 'Offline'
if (-not $Renderer) { $Renderer = $script:Prefs.Renderer }

try {
    Start-JrpgDisplay $Renderer ([bool]$Windowed)
    if ($Renderer -eq 'PowerShell' -and $script:Prefs.Window -eq 'Vollbild') {
        . (Join-Path $PSScriptRoot 'Module/System/VollbildStart.ps1')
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
