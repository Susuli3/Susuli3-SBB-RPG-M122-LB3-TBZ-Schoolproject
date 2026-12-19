#requires -Version 5.1
<#
SBB JRPG - Automated tests + demo (PowerShell 5.1)

Run:
    .\SBB-JRPG-Tests.ps1 -SelfTest  # Checks game rules automatically (original syntax)
    .\SBB-JRPG-Tests.ps1            # Same checks, -SelfTest optional
    .\SBB-JRPG-Tests.ps1 -Demo    # Shows the mechanics without input

All tests call the REAL functions from SBB-JRPG-Core-Modules-Router.ps1.
Default test/demo saves are separate from the normal game save.
Module/ muss ebenfalls im Projektordner liegen.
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

. (Join-Path $PSScriptRoot 'SBB-JRPG-Core-Modules-Router.ps1')
# Der Save-Pfad liegt im Speicher-Modul, nicht im Tests-Script.
Set-SaveFile $SavePath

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
    # TEST 1: HP-Verlust darf den Angriff NICHT verändern.
    $oldAtk = (Get-Stats $g.Player).Attack
    [void](Deal-Damage $g.Player 10)
    Assert-True ((Get-Stats $g.Player).Attack -eq $oldAtk) 'Normal HP damage does NOT reduce ATK'
    # TEST 2: Entfernte Fahrgäste ändern Personenzahl UND Angriff.
    $passengerCountBefore = (Get-Stats $g.Player).Passengers
    $atk0 = (Get-Stats $g.Player).Attack
    [void](Eject-Passengers $g.Player 5)
    Assert-True (((Get-Stats $g.Player).Passengers -lt $passengerCountBefore) -and ((Get-Stats $g.Player).Attack -lt $atk0)) 'Ejection reduces passengers and ATK'
    $g.Player.HP = (Get-Stats $g.Player).MaxHP
    # TEST 3: Entgleisung deaktiviert Werte eines Wagens.
    Assert-True (Derail-Wagon $g.Player 0) 'Wagon can derail'
    Assert-True ((Get-Stats $g.Player).Attack -lt $atk0) 'Derailed wagon loses its effects'
    # TEST 4-6: Station nicht zweimal in Folge; Reparatur kostet zwei Nutzungen.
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
    # TEST 7: Der Bahnhof-Joker ist vom aktuellen Streckenabschnitt abhängig.
    $g.StageIndex = 1
    $g.Battle.Turn = 5
    Assert-True ((Can-Use-Station $g) -like 'Keine Station*') 'Station disabled on track without a stop'
    $g.StageIndex = 0
    # TEST 8: Spielstand als JSON speichern und wieder laden.
    Save-Game $g
    $h = Load-Game
    Assert-True (($null -ne $h) -and $h.StationUnlocked) 'JSON save/load roundtrip'

    # TEST 9: Niederlage -> HP 0, Rückkehr ins Depot (keine Gratisheilung).
    $verlust = New-Game (Offline-Route)
    $verlust.Battle = [pscustomobject]@{ Enemy = (New-Enemy $verlust); Turn = 1; TurnStarted = 1; BattleLog = @() }
    $verlust.Player.HP = 0
    End-Battle $verlust
    Assert-True (($verlust.Player.HP -eq 0) -and $verlust.ReturnToDepot -and
        ($verlust.Losses -eq 1) -and ($null -eq $verlust.Battle)) 'Niederlage: HP bleibt 0 und Depot-Flag wird gesetzt'
    $verlustGeladen = Load-Game
    Assert-True (($verlustGeladen.Player.HP -eq 0) -and $verlustGeladen.ReturnToDepot -and
        ($verlustGeladen.Losses -eq 1)) 'Niederlage: Depot-Flag und HP 0 werden gespeichert'

    # TEST 10: Alter Spielstand (ohne neue Eigenschaften) bleibt ladbar.
    $alt = New-Game (Offline-Route)
    $alt.PSObject.Properties.Remove('ReturnToDepot')
    $alt.PSObject.Properties.Remove('EnemyEventLog')
    Save-Game $alt
    $altGeladen = Load-Game
    Assert-True (($null -ne $altGeladen.PSObject.Properties['ReturnToDepot']) -and
        (-not $altGeladen.ReturnToDepot) -and
        ($null -ne $altGeladen.PSObject.Properties['EnemyEventLog'])) 'Alte Savefiles: fehlende Eigenschaften werden ergänzt'

    # TEST 11: Gegner-Meldungen werden unabhängig vom Spieler protokolliert.
    Add-EnemyLog $altGeladen '[Gegner] Testaktion.'
    Assert-True ((@($altGeladen.EnemyEventLog).Count -eq 1) -and
        (@($altGeladen.EventLog).Count -eq 0)) 'Getrennte Gegner-Meldungen funktionieren'

    # TEST 12: Der neue Depot-Service stellt einen Zug mit 0 HP wieder her.
    $probe = New-Game (Offline-Route)
    $probe.Player.HP = 0
    foreach ($w in @($probe.Player.Wagons)) { $w.Passengers = 0 }
    [void](Repair-TrainAtDepot $probe)
    Assert-True (($probe.Player.HP -eq (Get-Stats $probe.Player).MaxHP) -and
        ($probe.Player.HP -gt 1) -and ((Get-Stats $probe.Player).Passengers -gt 0)) 'Depot-Service: HP und Passagiere wiederhergestellt'

    # TEST 13: Alle sieben echten Module sind importiert.
    $moduleNames = @('Zug','Anzeige','Speicher','Strecke','Regeln','Ablauf','Depot')
    foreach ($n in $moduleNames) {
        Assert-True ($null -ne (Get-Module -Name $n)) ('PowerShell-Modul geladen: ' + $n)
    }

    # TEST 14: Jedes Modul besitzt ein gueltiges Manifest mit eigener Version.
    $manifestPfade = @(
        'Zug\Zug.psd1',
        'Anzeige\Anzeige.psd1',
        'Speicher\Speicher.psd1',
        'Strecke\Strecke.psd1',
        'Kampf\Regeln\Regeln.psd1',
        'Kampf\Ablauf\Ablauf.psd1',
        'Depot\Depot.psd1'
    )
    foreach ($relativerPfad in $manifestPfade) {
        $manifestPfad = Join-Path (Join-Path $PSScriptRoot 'Module') $relativerPfad
        $manifestInfo = Test-ModuleManifest -Path $manifestPfad -ErrorAction Stop
        $name = [System.IO.Path]::GetFileNameWithoutExtension($manifestPfad)
        $geladen = Get-Module -Name $name
        Assert-True (($null -ne $manifestInfo) -and
            ($null -ne $geladen) -and
            ($geladen.Version.ToString() -eq '1.0.0') -and
            ($null -ne (Get-Command -Module $name -ErrorAction SilentlyContinue)))
            ('Manifest und Exporte geladen: ' + $name)
    }

    Say ''; Say '    ALLE SELBSTTESTS BESTANDEN'
    if (Test-Path $script:SaveFile) { Remove-Item $script:SaveFile -Force }
    # Eigene Test-Backups aufräumen, niemals die normalen Spieler-Saves.
    $testBackupOrdner = Join-Path (Split-Path -Parent $script:SaveFile) 'backups'
    if (Test-Path $testBackupOrdner) {
        $saveName = [System.IO.Path]::GetFileNameWithoutExtension($script:SaveFile)
        Get-ChildItem -LiteralPath $testBackupOrdner -Filter ($saveName + '.backup*.json') -File |
            Remove-Item -Force
    }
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
