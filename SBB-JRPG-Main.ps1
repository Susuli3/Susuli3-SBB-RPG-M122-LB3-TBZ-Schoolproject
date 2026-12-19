#requires -Version 5.1
<#
SBB JRPG - Game launcher (M122, PowerShell 5.1)

Starts the CLI game and loads the shared functions from SBB-JRPG-Core.ps1.
Automated tests and the demonstration have been moved to SBB-JRPG-Tests.ps1.
Keep all three .ps1 files together in the same folder.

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
if ([string]::IsNullOrWhiteSpace($SavePath)) {
    $SavePath = Join-Path $PSScriptRoot 'SBB-JRPG-save.json'
}
$script:SaveFile = $SavePath

# Dot-sourcing makes the game functions available without starting a second game.
. (Join-Path $PSScriptRoot 'SBB-JRPG-Core.ps1')

try {
    Show-Section 'SBB JRPG - M122 (CLI-Prototyp)'
    $game = $null
    if (-not $NewGame) { $game = Load-Game }
    if ($null -eq $game) {
        $route = Get-Route ([bool]$Offline)
        if ($EnemyFormation) {
            $types = @($EnemyFormation.Split(',') | ForEach-Object { $_.Trim() } | Where-Object { $_ -in @('First','Second','Restaurant') } | Select-Object -First 5)
            if ($types.Count -gt 0) { $route.Formation = $types; $route.FormationSource = 'BENUTZER-TESTFORMATION (simuliert)' }
        }
        elseif (-not $Offline -and $FormationKey -and $FormationTrainNumber) {
            $route.Formation = @(Get-FormationTypes $FormationKey $FormationTrainNumber $FormationEVU)
            if (@($route.Formation).Count -gt 0) { $route.FormationSource = 'API (erkennbare Fahrzeugklassen, teilweise)' }
        }
        $game = New-Game $route
        Save-Game $game
    }
    Say ('Spielstand: ' + $script:SaveFile)
    while ($true) {
        if ($null -ne $game.Battle) { Battle-Loop $game; continue }
        Show-Section 'HAUPTMENÜ'
        Say ('    Level {0}   |   Siege {1}   |   Niederlagen {2}' -f $game.Level,$game.Wins,$game.Losses)
        Say ('    Guthaben: CHF {0}' -f $game.Player.Money)
        if ($game.Ending) { Say ('    Letztes Ende: ' + $game.Ending) }
        Say ''
        Show-MenuOption '1' 'Nächster Kampf / Fahrt'
        Show-MenuOption '2' 'Depot / Shop'
        Show-MenuOption '3' 'Zugstatus und Strecke'
        Show-MenuOption '4' 'Speichern'
        Show-MenuOption '5' 'Neue Route (API / Offline)'
        Say ''
        Show-MenuOption '0' 'Spiel beenden'
        Say ''
        $choice = Read-Choice 'Auswahl'
        switch ($choice) {
            '1' {
                if (-not $game.InRun) { $game.StageIndex = 0; $game.InRun = $true; $game.Ending = '' }
                Begin-Battle $game; Battle-Loop $game
            }
            '2' { Depot-Loop $game }
            '3' { Show-Train $game.Player; Show-Stage $game }
            '4' { Save-Game $game; Say 'Gespeichert.' }
            '5' { $game.Route = Get-Route ([bool]$Offline); $game.StageIndex = 0; $game.InRun = $false; $game.Ending = ''; Save-Game $game; Say 'Route neu geladen.' }
            '0' { Save-Game $game; Say 'Spiel beendet.'; return }
            default { Say 'Ungültige Auswahl.' }
        }
    }
}
catch {
    Write-Host ('FEHLER: ' + $_.Exception.Message) -ForegroundColor Red
    Write-Host ('Ort: ' + $_.ScriptStackTrace) -ForegroundColor DarkGray
    exit 1
}
