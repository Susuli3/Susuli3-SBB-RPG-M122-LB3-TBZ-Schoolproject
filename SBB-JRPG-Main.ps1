#requires -Version 5.1
<#
SBB JRPG v0.17 - Spieleinstieg und Navigation (PowerShell 7.6 LTS)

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
    [switch]$Windowed,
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

. (Join-Path $PSScriptRoot 'Module/System/VollbildStart.ps1')
if (Start-GameFullscreen -EntryPath $PSCommandPath -EntryParameters $PSBoundParameters) { return }

$ErrorActionPreference = 'Stop'
$script:OfflineMode = [bool]$Offline
$script:SelectedSavePath = ''
$script:GameProjectRoot = $PSScriptRoot
# Gemeinsame Initialisierung: UTF-8 und Spielmodule.
. (Join-Path $PSScriptRoot 'Module/System/Initialisierung.ps1')
Set-RouteEndpoints $From $To

# Interne Spielabläufe im selben Skript-Scope laden.
. (Join-Path $PSScriptRoot 'Module/System/Spielstart/SpielstandAuswahl.ps1')
. (Join-Path $PSScriptRoot 'Module/System/Spielstart/SpielstandStart.ps1')
. (Join-Path $PSScriptRoot 'Module/System/Spielstart/Einstellungen.ps1')
. (Join-Path $PSScriptRoot 'Module/System/Spielstart/FahrtenMenue.ps1')
. (Join-Path $PSScriptRoot 'Module/System/Spielstart/SpielSchleife.ps1')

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
        Show-TitleArt
        Say (Get-GameText 'Visual.TitelUnterzeile')
        Show-MenuGrid ([ordered]@{
            '1' = (Get-GameText 'Hauptmenue.SpielStarten')
            '2' = (Get-GameText 'Hauptmenue.Einstellungen3')
            'H' = (Get-GameText 'Hauptmenue.Spielhandbuch')
            '0' = (Get-GameText 'Hauptmenue.SpielBeenden')
        })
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
