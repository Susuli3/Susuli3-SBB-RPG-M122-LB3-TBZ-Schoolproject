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

# ---------- Automatisierte Tests ----------
# Die Tests pruefen Spielregeln und Persistenz mit der Offline-Strecke.
# Sie pruefen bewusst keine reale HTTP-Erreichbarkeit.
function Assert-True([bool]$Condition, [string]$Message) {
    if (-not $Condition) { throw ('SELFTEST FAILED: ' + $Message) }
    Say ('    [OK] ' + $Message)
}
function Run-SelfTest {
    Show-Section 'SBB JRPG - SELBSTTEST'
    Say '    Prüft Kernmechaniken automatisch.'
    Say ''
    $route = Offline-Route
    $game = New-Game $route
    # TEST 1: HP-Verlust darf den Angriff NICHT verändern.
    $attackBeforeDamage = (Get-Stats $game.Player).Attack
    [void](Deal-Damage $game.Player 10)
    Assert-True ((Get-Stats $game.Player).Attack -eq $attackBeforeDamage) 'Normal HP damage does NOT reduce ATK'
    # TEST 2: Entfernte Fahrgäste ändern Personenzahl UND Angriff.
    $passengerCountBefore = (Get-Stats $game.Player).Passengers
    $attackBeforeEjection = (Get-Stats $game.Player).Attack
    [void](Eject-Passengers $game.Player 5)
    Assert-True (
        ((Get-Stats $game.Player).Passengers -lt $passengerCountBefore) -and
        ((Get-Stats $game.Player).Attack -lt $attackBeforeEjection)
    ) 'Ejection reduces passengers and ATK'
    $game.Player.HP = (Get-Stats $game.Player).MaxHP
    # TEST 3: Entgleisung deaktiviert Werte eines Wagens.
    Assert-True (Derail-Wagon $game.Player 0) 'Wagon can derail'
    Assert-True ((Get-Stats $game.Player).Attack -lt $attackBeforeEjection) 'Derailed wagon loses its effects'
    # TEST 4-6: Station nicht zweimal in Folge; Reparatur kostet zwei Nutzungen.
    $game.StationUnlocked = $true
    $game.Battle = [pscustomobject]@{
        Enemy = (New-Enemy $game)
        Turn = 1
        BattleLog = @()
    }
    $stationResult = Use-Station $game 'R' 0
    Assert-True (($stationResult -like 'Bahnhof:*') -and $game.Player.Wagons[0].Derailed) 'First reattachment use is partial'
    $game.Battle.Turn = 2
    $stationResult = Use-Station $game 'R' 0
    Assert-True ($stationResult -notlike 'Bahnhof:*') 'Consecutive station actions blocked'
    $game.Battle.Turn = 3
    $stationResult = Use-Station $game 'R' 0
    Assert-True (($stationResult -like 'Bahnhof:*') -and -not $game.Player.Wagons[0].Derailed) 'Non-consecutive second reattachment works'
    # TEST 7: Der Bahnhof-Joker ist vom aktuellen Streckenabschnitt abhängig.
    $game.StageIndex = 1
    $game.Battle.Turn = 5
    Assert-True ((Can-Use-Station $game) -like 'Keine Station*') 'Station disabled on track without a stop'
    $game.StageIndex = 0
    # TEST 8: Spielstand als JSON speichern und wieder laden.
    Save-Game $game
    $loadedGame = Load-Game
    Assert-True (($null -ne $loadedGame) -and $loadedGame.StationUnlocked) 'JSON save/load roundtrip'

    # TEST 9: Niederlage -> HP 0, Rückkehr ins Depot (keine Gratisheilung).
    $verlust = New-Game (Offline-Route)
    $verlust.Battle = [pscustomobject]@{
        Enemy = (New-Enemy $verlust)
        Turn = 1
        TurnStarted = 1
        BattleLog = @()
    }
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

    # TEST 13-14: Alle sieben Module sind ueber ihre Manifeste geladen.
    # Die Manifeste haben wieder die offiziellen Modulnamen (z. B. Zug.psd1).
    # Geprueft wird trotzdem anhand des Ordners, damit auch verschachtelte Module passen.
    $manifestPfade = @(
        'Zug\Zug.psd1'
        'Anzeige\Anzeige.psd1'
        'Speicher\Speicher.psd1'
        'Strecke\Strecke.psd1'
        'Kampf\Regeln\Regeln.psd1'
        'Kampf\Ablauf\Ablauf.psd1'
        'Depot\Depot.psd1'
    )

    foreach ($relativerPfad in $manifestPfade) {
        $manifestPfad = Join-Path (Join-Path $PSScriptRoot 'Module') $relativerPfad
        $manifestInfo = Test-ModuleManifest -Path $manifestPfad -ErrorAction Stop
        $moduleOrdner = Split-Path -Parent $manifestPfad
        $geladen = Get-Module | Where-Object { $_.ModuleBase -eq $moduleOrdner } |
            Select-Object -First 1

        Assert-True ($null -ne $geladen) ('Echtes Modul geladen: ' + $relativerPfad)
        Assert-True (
            ($null -ne $manifestInfo) -and
            ($geladen.Version.ToString() -eq $manifestInfo.Version.ToString()) -and
            (@($geladen.ExportedCommands.Keys).Count -gt 0)
        ) ('Manifest und Exporte korrekt: ' + $relativerPfad)
    }

    # TEST 15: Sechs Datentabellen koennen als reine Daten gelesen werden.
    $datenDateien = @(
        'Zug\Daten\Wagentypen.psd1'
        'Zug\Daten\Zugtypen.psd1'
        'Zug\Daten\Personengruppen.psd1'
        'Strecke\Daten\OfflineStrecken.psd1'
        'Strecke\Daten\Gegnerformationen.psd1'
        'Depot\Daten\Upgrades.psd1'
    )

    foreach ($relativerPfad in $datenDateien) {
        $dateiPfad = Join-Path (Join-Path $PSScriptRoot 'Module') $relativerPfad
        $tabelle = Import-PowerShellDataFile -Path $dateiPfad -ErrorAction Stop
        Assert-True ($null -ne $tabelle -and $tabelle.Count -gt 0) ('Datentabelle lesbar: ' + $relativerPfad)
    }

    # TEST 16: Die bestehenden Wagen- und Evolution-Werte gelten weiterhin.
    $zweiteKlasse = Get-WagonDefinition 'Second'
    $ersteKlasse = Get-WagonDefinition 'First'
    Assert-True (
        ($zweiteKlasse.CapacityPerDeck -eq 40) -and
        ($ersteKlasse.CapacityPerDeck -eq 24) -and
        ((New-Wagon 'Second').Capacity -eq 40) -and
        ((New-Wagon 'First').Capacity -eq 24)
    ) 'Wagenvorlagen liefern die bisherigen Kapazitaeten'

    # Bekannte Passagierwerte sichern auch die unveraenderten HP-/ATK-Formeln.
    $statsTrain = New-Train 'Wertetest' 'S' @(
        (New-Wagon 'Second' 1 20),
        (New-Wagon 'First' 1 20)
    )
    $stats = Get-Stats $statsTrain
    Assert-True (($stats.MaxHP -eq 66) -and ($stats.Attack -eq 28)) 'HP und Angriff bleiben unveraendert'

    $trainForEvolution = New-Train 'Testzug' 'S' @((New-Wagon 'Second'))
    $evolution = Get-NextTrainEvolution $trainForEvolution
    Assert-True (
        $evolution.Available -and $evolution.Cost -eq 90 -and
        $evolution.NextCategory -eq 'IR' -and
        $evolution.NewName -eq 'InterRegio Helvetia'
    ) 'Zugtypen-Tabelle liefert die bisherige Evolution'

    # TEST 17: Gruppenwerte und Bildschirmbeschreibung haben eine Quelle.
    $schoolGroup = Get-PassengerItemDefinition 'S'
    $vipGroup = Get-PassengerItemDefinition 'V'
    Assert-True (
        ($schoolGroup.Passengers -eq 6) -and ($schoolGroup.Price -eq 12) -and
        ($vipGroup.Passengers -eq 4) -and ($vipGroup.Price -eq 15) -and
        ((Person-ItemDescription 'S') -eq $schoolGroup.Description)
    ) 'Personen-Items und Anzeigen nutzen dieselben Daten'

    # TEST 18: Die alte Offline-Route wurde verlustfrei uebernommen.
    $testRoute = Offline-Route
    Assert-True (
        ($testRoute.Source -eq 'OFFLINE / SIMULIERT') -and
        (@($testRoute.Stages).Count -eq 3) -and
        ($testRoute.Stages[1].Construction) -and
        ($testRoute.Stages[1].Delay -eq 5)
    ) 'Offline-Streckentabelle erzeugt die bisherigen Etappen'

    $formationGame = New-Game $testRoute
    $formationGame.Route.Category = 'IC'
    $formationEnemy = New-Enemy $formationGame
    $enemyKinds = @($formationEnemy.Wagons | ForEach-Object { $_.Kind }) -join ','
    Assert-True ($enemyKinds -eq 'First,Second,Restaurant,First') 'Gegnerformationen bleiben unveraendert'

    # TEST 19: Die aktuelle Datenquelle ist kein generisches 'Route neu geladen'.
    # Auch ältere Offline-Saves behalten eine verständliche Bezeichnung.
    $forcedOfflineRoute = Get-Route $true
    Assert-True (
        (Get-RouteSourceLabel $forcedOfflineRoute) -eq 'OFFLINE (manuell)'
    ) 'Manueller Offline-Modus wird sichtbar gekennzeichnet'

    $apiRoute = [pscustomobject]@{ Source = 'ECHT: Transport API (Stops, Verspätung, Auslastungsstufe)' }
    Assert-True (
        (Get-RouteSourceLabel $apiRoute) -eq 'LIVE-API (Fahrplan)'
    ) 'Live-Datenquelle wird sichtbar gekennzeichnet'

    $fallbackRoute = [pscustomobject]@{ Source = 'OFFLINE / SIMULIERT (API-Fallback)' }
    Assert-True (
        (Get-RouteSourceLabel $fallbackRoute) -eq 'OFFLINE (API-Fallback)'
    ) 'API-Fallback wird sichtbar gekennzeichnet'

    Assert-True (
        (Get-RouteSourceLabel (Offline-Route)) -eq 'OFFLINE (simuliert)'
    ) 'Alte Offline-Spielstände erhalten weiterhin eine korrekte Kennzeichnung'

    # TEST 20: Das gemeinsame Layout richtet Texte aus, ohne Tabellen zu erzeugen.
    $menuOptions = @(
        [pscustomobject]@{
            Taste = '[1]'; Artikel = '2. Klasse'; Preis = 'CHF 45'
            Wirkung = 'Robuster Standardwagen: viele Passagiere, viel HP, wenig Schaden.'
        }
        [pscustomobject]@{
            Taste = '[7]'; Artikel = 'Zug-Evolution'; Preis = 'CHF 140'
            Wirkung = 'Doppelte Kapazitaet fuer geeignete Wagen ohne Werteverlust.'
        }
    )

    $wideMenu = @(Format-MenuOptions -Options $menuOptions -MaxWidth 120)
    Assert-True (
        ($wideMenu.Count -eq 2) -and
        ($wideMenu[0].StartsWith('    [1]')) -and
        ($wideMenu[1].StartsWith('    [7]')) -and
        (($wideMenu -join ' ') -like '*Robuster Standardwagen: viele Passagiere, viel HP, wenig Schaden.*') -and
        (-not (($wideMenu -join ' ') -like '*Taste*Artikel*Preis*Wirkung*'))
    ) 'Layout: [Taste]-Menue statt unnoetiger Tabellenkoepfe'

    # Auch ueber unterschiedliche Kategorien hinweg bleiben Preis und Textanfang ausgerichtet.
    $singleFirst = @(Format-MenuOptions -Options @($menuOptions[0]) -WidthOptions $menuOptions -MaxWidth 120)
    $singleSecond = @(Format-MenuOptions -Options @($menuOptions[1]) -WidthOptions $menuOptions -MaxWidth 120)
    $firstDescriptionColumn = $singleFirst[0].IndexOf('Robuster Standardwagen')
    $secondDescriptionColumn = $singleSecond[0].IndexOf('Doppelte Kapazitaet')
    Assert-True (
        ($firstDescriptionColumn -gt 0) -and
        ($firstDescriptionColumn -eq $secondDescriptionColumn)
    ) 'Layout: Beschreibungen bleiben ueber alle Depot-Kategorien ausgerichtet'

    # Schmale Fenster erhalten den kompletten Text auf Folgezeilen.
    $narrowMenu = @(Format-MenuOptions -Options $menuOptions -MaxWidth 45)
    $narrowText = ($narrowMenu -join ' ')
    Assert-True (
        ($narrowMenu.Count -gt 2) -and
        (@($narrowMenu | Where-Object { $_.Length -gt 45 }).Count -eq 0) -and
        ($narrowText -like '*ohne Werteverlust.*') -and
        ($narrowText -like '*wenig Schaden.*')
    ) 'Layout: lange Depot-Beschreibungen bleiben bei schmalem Fenster vollstaendig'

    # Statusfelder bleiben beschriftete Zeilen und umbrechen ohne Abschneiden.
    $statusLines = @(Format-InlineFields -Fields @(
        'HP 94/94', 'Angriff 32', 'Passagiere 54/64', 'Energie 6/6'
    ) -MaxWidth 35)
    Assert-True (
        ($statusLines.Count -gt 1) -and
        (@($statusLines | Where-Object { $_.Length -gt 35 }).Count -eq 0) -and
        (($statusLines -join ' ') -like '*Passagiere 54/64*') -and
        (($statusLines -join ' ') -like '*Energie 6/6*')
    ) 'Layout: dynamische Statuszeilen im bisherigen Stil'

    # TEST 21: Wagenzeilen werden aus allen Zeilen gemeinsam ausgerichtet.
    # In einem breiten Terminal stehen die Passagier- und Statuswerte
    # in denselben Spalten, unabhaengig von Wagennamen und Zahlenlaengen.
    $wagonRows = @(
        [pscustomobject]@{ Fields = @('Wagen 1: 2. Klasse', 'Passagiere 34/40', 'aktiv') }
        [pscustomobject]@{ Fields = @('Wagen 2: Restaurant', 'Passagiere 0/0', 'ENTGLEIST') }
    )
    $wideWagons = @(Format-AlignedRows -Rows $wagonRows -MaxWidth 100)
    Assert-True (
        ($wideWagons.Count -eq 2) -and
        ($wideWagons[0].IndexOf('Passagiere') -eq $wideWagons[1].IndexOf('Passagiere')) -and
        ($wideWagons[0].IndexOf('aktiv') -eq $wideWagons[1].IndexOf('ENTGLEIST'))
    ) 'Layout: Wagen- und Statusspalten sind zeilenuebergreifend ausgerichtet'

    # Bei 45 Zeichen muessen BEIDE Wagen auf dieselbe vertikale
    # Darstellung umschalten; keine sichtbare Information geht verloren.
    $narrowWagons = @(Format-AlignedRows -Rows $wagonRows -MaxWidth 45)
    $narrowWagonsText = $narrowWagons -join ' '
    Assert-True (
        ($narrowWagons.Count -ge 4) -and
        (@($narrowWagons | Where-Object { $_.Length -gt 45 }).Count -eq 0) -and
        ($narrowWagonsText.Contains('Wagen 1: 2. Klasse')) -and
        ($narrowWagonsText.Contains('Wagen 2: Restaurant')) -and
        ($narrowWagonsText.Contains('Passagiere 34/40')) -and
        ($narrowWagonsText.Contains('Passagiere 0/0'))
    ) 'Layout: schmale Wagenansicht bleibt einheitlich und vollstaendig'

    # TEST 22: Beschreibungen bleiben an der gleichen Spalte, auch
    # wenn zwei Depot-Kategorien getrennt ausgegeben werden.
    $wideAligned = @(
        Format-MenuOptions -Options @($menuOptions[0]) -WidthOptions $menuOptions -MaxWidth 120
    )
    $wideAlignedOther = @(
        Format-MenuOptions -Options @($menuOptions[1]) -WidthOptions $menuOptions -MaxWidth 120
    )
    Assert-True (
        ($wideAligned[0].IndexOf('Robuster Standardwagen') -eq
            $wideAlignedOther[0].IndexOf('Doppelte Kapazitaet')) -and
        (@($wideAligned + $wideAlignedOther | Where-Object { $_.Length -gt 120 }).Count -eq 0)
    ) 'Layout: Depot-Optionen bleiben ueber Kategorien hinweg identisch ausgerichtet'

    Say ''
    Say '    ALLE SELBSTTESTS BESTANDEN'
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
    $game = New-Game (Offline-Route)
    Show-Train $game.Player
    Show-Subsection 'Normale HP-Schäden lassen ATK unverändert'
    $before = (Get-Stats $game.Player).Attack
    Say ('15 Schaden: ' + (Deal-Damage $game.Player 15))
    Say ('ATK vorher/nachher: ' + $before + '/' + (Get-Stats $game.Player).Attack)
    Show-Subsection 'Ticket-Kontrolle / Personenentfernung'
    $enemy = New-Enemy $game
    Say (Inspector-Check $game.Player $enemy)
    Say ('Eject 5: ' + (Eject-Passengers $enemy 5) + ' | Feind-ATK: ' + (Get-Stats $enemy).Attack)
    Show-Subsection 'Personen-Items: Schüler und VIP'
    $game.Player.SchoolGroups = 1
    Say (Use-PassengerItem $game.Player 'S')
    Show-Subsection 'Wagen entgleisen; Restaurant-Effekte aus'
    [void](Derail-Wagon $game.Player 2)
    Say ('Restaurant aktiv? ' + (Has-Restaurant $game.Player))
    Show-Subsection 'Depot: Joker gekauft, Doppelstock-Wagen'
    $game.StationUnlocked = $true
    $game.Player.Wagons[0].Decks = 2
    $game.Player.Wagons[0].Capacity *= 2
    Say ('Wagenkapazität nach Evolution: ' + $game.Player.Wagons[0].Capacity)
    $game.Battle = [pscustomobject]@{
        Enemy = $enemy
        Turn = 1
        BattleLog = @()
    }
    Say (Use-Station $game 'R' 2)
    $game.Battle.Turn = 2
    Say (Use-Station $game 'R' 2)
    $game.Battle.Turn = 3
    Say (Use-Station $game 'R' 2)
    Say ('Restaurant aktiv nach Reparatur? ' + (Has-Restaurant $game.Player))
    Show-Subsection 'Bahnhof: Passagiere aufstocken / Überfüllung'
    $game.Battle.Turn = 5
    Say (Use-Station $game 'P')
    Show-Subsection 'Stage 2: kein Bahnhof'
    $game.StageIndex = 1
    $game.Battle.Turn = 7
    Say (Can-Use-Station $game)
    $game.StageIndex = 0
    Save-Game $game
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
