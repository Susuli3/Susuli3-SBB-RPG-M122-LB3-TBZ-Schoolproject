#requires -Version 5.1
<#
SBB JRPG - Automated tests + demo (PowerShell 5.1)

Run:
    .\SBB-JRPG-Tests.ps1 -SelfTest  # Checks game rules automatically (original syntax)
    .\SBB-JRPG-Tests.ps1            # Same checks, -SelfTest optional
    .\SBB-JRPG-Tests.ps1 -Demo    # Shows the mechanics without input

All tests call the REAL functions from SBB-JRPG-Core.ps1.
Default test/demo saves are separate from the normal game save.
Keep this file next to SBB-JRPG-Core.ps1.
#>
[CmdletBinding()]
param(
    [switch]$Demo,
    [switch]$SelfTest, # Preserved explicit test flag; tests also run by default.
    [string]$SavePath = ''
)

$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($SavePath)) {
    if ($Demo) { $SavePath = Join-Path $PSScriptRoot 'SBB-JRPG-demo.json' }
    else { $SavePath = Join-Path $PSScriptRoot 'SBB-JRPG-selftest.json' }
}
$script:SaveFile = $SavePath

. (Join-Path $PSScriptRoot 'SBB-JRPG-Core.ps1')

# ---------- Assertions and automated checks ----------
function Assert-True([bool]$Condition, [string]$Message) {
    if (-not $Condition) { throw ('SELFTEST FAILED: ' + $Message) }
    Say ('    [OK] ' + $Message)
}
function Run-SelfTest {
    Show-Section 'SBB JRPG - SELBSTTEST'
    Say '    Prüft Kernmechaniken automatisch.'
    Say ''
    $route = Offline-Route
    $g = New-Game $route
    $oldAtk = (Get-Stats $g.Player).Attack
    [void](Deal-Damage $g.Player 10)
    Assert-True ((Get-Stats $g.Player).Attack -eq $oldAtk) 'Normal HP damage does NOT reduce ATK'
    $pax0 = (Get-Stats $g.Player).Passengers
    $atk0 = (Get-Stats $g.Player).Attack
    [void](Eject-Passengers $g.Player 5)
    Assert-True (((Get-Stats $g.Player).Passengers -lt $pax0) -and ((Get-Stats $g.Player).Attack -lt $atk0)) 'Ejection reduces passengers and ATK'
    $g.Player.HP = (Get-Stats $g.Player).MaxHP
    Assert-True (Derail-Wagon $g.Player 0) 'Wagon can derail'
    Assert-True ((Get-Stats $g.Player).Attack -lt $atk0) 'Derailed wagon loses its effects'
    $g.StationUnlocked = $true
    $g.Battle = [pscustomobject]@{ Enemy = (New-Enemy $g); Turn = 1; BattleLog = @() }
    $r = Use-Station $g 'R' 0
    Assert-True (($r -like 'Bahnhof:*') -and $g.Player.Wagons[0].Derailed) 'First reattachment use is partial'
    $g.Battle.Turn = 2
    $r = Use-Station $g 'R' 0
    Assert-True ($r -notlike 'Bahnhof:*') 'Consecutive station actions blocked'
    $g.Battle.Turn = 3
    $r = Use-Station $g 'R' 0
    Assert-True (($r -like 'Bahnhof:*') -and -not $g.Player.Wagons[0].Derailed) 'Non-consecutive second reattachment works'
    $g.StageIndex = 1
    $g.Battle.Turn = 5
    Assert-True ((Can-Use-Station $g) -like 'Keine Station*') 'Station disabled on track without a stop'
    $g.StageIndex = 0
    Save-Game $g
    $h = Load-Game
    Assert-True (($null -ne $h) -and $h.StationUnlocked) 'JSON save/load roundtrip'
    Say ''; Say '    ALLE SELBSTTESTS BESTANDEN'
    if (Test-Path $script:SaveFile) { Remove-Item $script:SaveFile -Force }
}

# ---------- Noninteractive mechanic demonstration ----------
function Run-Demo {
    Show-Section 'SBB JRPG - DEMO'
    $g = New-Game (Offline-Route)
    Show-Train $g.Player
    Show-Subsection 'Normale HP-Schäden lassen ATK unverändert'
    $before = (Get-Stats $g.Player).Attack
    Say ('15 Schaden: ' + (Deal-Damage $g.Player 15))
    Say ('ATK vorher/nachher: ' + $before + '/' + (Get-Stats $g.Player).Attack)
    Show-Subsection 'Ticket-Kontrolle / Personenentfernung'
    $e = New-Enemy $g
    Say (Inspector-Check $g.Player $e)
    Say ('Eject 5: ' + (Eject-Passengers $e 5) + ' | Feind-ATK: ' + (Get-Stats $e).Attack)
    Show-Subsection 'Personen-Items: Schüler und VIP'
    $g.Player.SchoolGroups = 1
    Say (Use-PassengerItem $g.Player 'S')
    Show-Subsection 'Wagen entgleisen; Restaurant-Effekte aus'
    [void](Derail-Wagon $g.Player 2)
    Say ('Restaurant aktiv? ' + (Has-Restaurant $g.Player))
    Show-Subsection 'Depot: Joker gekauft, Doppelstock-Wagen'
    $g.StationUnlocked = $true
    $g.Player.Wagons[0].Decks = 2
    $g.Player.Wagons[0].Capacity *= 2
    Say ('Wagenkapazität nach Evolution: ' + $g.Player.Wagons[0].Capacity)
    $g.Battle = [pscustomobject]@{ Enemy = $e; Turn = 1; BattleLog = @() }
    Say (Use-Station $g 'R' 2)
    $g.Battle.Turn = 2
    Say (Use-Station $g 'R' 2)
    $g.Battle.Turn = 3
    Say (Use-Station $g 'R' 2)
    Say ('Restaurant aktiv nach Reparatur? ' + (Has-Restaurant $g.Player))
    Show-Subsection 'Bahnhof: Passagiere aufstocken / Überfüllung'
    $g.Battle.Turn = 5
    Say (Use-Station $g 'P')
    Show-Subsection 'Stage 2: kein Bahnhof'
    $g.StageIndex = 1; $g.Battle.Turn = 7
    Say (Can-Use-Station $g)
    $g.StageIndex = 0
    Save-Game $g
    Say ('Demo-Save: ' + $script:SaveFile)
    Say 'Demo-Ende (kein interaktiver Kampf); für Vollspiel ohne -Demo starten.'
}

# ---------- Test runner ----------
try {
    if ($Demo) { Run-Demo }
    else { Run-SelfTest }
}
catch {
    Write-Host ('TEST-FEHLER: ' + $_.Exception.Message) -ForegroundColor Red
    Write-Host ('Ort: ' + $_.ScriptStackTrace) -ForegroundColor DarkGray
    exit 1
}
