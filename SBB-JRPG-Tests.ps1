#requires -Version 5.1
<#
SBB JRPG - Automatische Selbsttests und Demo (PowerShell 7.6, v0.13.2)

Run:
    .\SBB-JRPG-Tests.ps1 -SelfTest  # Prueft alle Spielregeln automatisch
    .\SBB-JRPG-Tests.ps1            # Gleiche Tests ohne Parameter
    .\SBB-JRPG-Tests.ps1 -Demo      # Zeigt die Mechaniken ohne Eingaben

Alle Tests nutzen die echten Funktionen aus den über Module/System/Initialisierung.ps1 geladenen Modulen.
Test- und Demo-Spielstaende sind von normalen Spielstaenden getrennt.
Module/ muss ebenfalls im Projektordner liegen.
#>
[CmdletBinding()]
param(
    [switch]$Demo,
    [switch]$SelfTest, # Preserved explicit test flag; tests also run by default.
    [string]$SavePath = ''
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
if ([string]::IsNullOrWhiteSpace($SavePath)) {
    if ($Demo) { $SavePath = Join-Path $PSScriptRoot 'SBB-JRPG-demo.json' }
    else { $SavePath = Join-Path $PSScriptRoot 'SBB-JRPG-selftest.json' }
}
$script:SaveFile = $SavePath

# Gemeinsame Initialisierung: UTF-8 und Spielmodule.
. (Join-Path $PSScriptRoot 'Module/System/Initialisierung.ps1')
# Der Save-Pfad liegt im Speicher-Modul, nicht im Tests-Script.
Set-SaveFile $SavePath

. (Join-Path $PSScriptRoot 'Tests\Regression.ps1')
. (Join-Path $PSScriptRoot 'Tests\BuilderUndGesundheit.ps1')
. (Join-Path $PSScriptRoot 'Tests\HalteplanUndFormation.ps1')
. (Join-Path $PSScriptRoot 'Tests\SpielablaufUndBelohnungen.ps1')
. (Join-Path $PSScriptRoot 'Tests\WirtschaftUndFaehigkeiten.ps1')
. (Join-Path $PSScriptRoot 'Tests\Benutzerfreundlichkeit.ps1')
. (Join-Path $PSScriptRoot 'Tests/PowerShell76.ps1')
. (Join-Path $PSScriptRoot 'Tests/Spielhandbuch.ps1')

# ---------- Automatisierte Tests ----------
# Die Tests pruefen Spielregeln und Persistenz mit der Offline-Strecke.
# Sie pruefen bewusst keine reale HTTP-Erreichbarkeit.
function Assert-True([bool]$Condition, [string]$Message) {
    if (-not $Condition) { throw ('SELBSTTEST FEHLGESCHLAGEN: ' + $Message) }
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
    Assert-True ((Get-Stats $game.Player).Attack -eq $attackBeforeDamage) 'Normaler HP-Schaden reduziert den Angriff nicht'
    # TEST 2: Entfernte Fahrgäste ändern Personenzahl UND Angriff.
    $passengerCountBefore = (Get-Stats $game.Player).Passengers
    $attackBeforeEjection = (Get-Stats $game.Player).Attack
    [void](Eject-Passengers $game.Player 5)
    Assert-True (
        ((Get-Stats $game.Player).Passengers -lt $passengerCountBefore) -and
        ((Get-Stats $game.Player).Attack -lt $attackBeforeEjection)
    ) 'Fahrgastentfernung reduziert Passagiere und Angriff'
    $game.Player.HP = (Get-Stats $game.Player).MaxHP
    # TEST 3: Entgleisung deaktiviert Werte eines Wagens.
    Assert-True (Derail-Wagon $game.Player 0) 'Wagen kann entgleisen'
    Assert-True ((Get-Stats $game.Player).Attack -lt $attackBeforeEjection) 'Entgleister Wagen verliert seine Effekte'
    # TEST 4-6: Station nicht zweimal in Folge; Reparatur kostet zwei Nutzungen.
    $game.StationUnlocked = $true
    $game.Battle = [pscustomobject]@{
        Enemy = (New-Enemy $game)
        Turn = 1
        BattleLog = @()
    }
    $stationResult = Use-Station $game 'R' 0
    Assert-True (($stationResult -like 'Bahnhof:*') -and $game.Player.Wagons[0].Derailed) 'Erstes Wiederanhängen ist nur ein Teilschritt'
    $game.Battle.Turn = 2
    $stationResult = Use-Station $game 'R' 0
    Assert-True ($stationResult -notlike 'Bahnhof:*') 'Bahnhofaktionen in aufeinanderfolgenden Runden gesperrt'
    $game.Battle.Turn = 3
    $stationResult = Use-Station $game 'R' 0
    Assert-True (($stationResult -like 'Bahnhof:*') -and -not $game.Player.Wagons[0].Derailed) 'Zweiter Wiederanhängeschritt in späterer Runde funktioniert'
    # TEST 7: Der Bahnhof-Joker ist vom aktuellen Streckenabschnitt abhängig.
    $game.StageIndex = 1
    $game.Battle.Turn = 5
    Assert-True ((Can-Use-Station $game) -like 'Keine Station*') 'Bahnhof-Joker ohne Haltestelle nicht verfügbar'
    $game.StageIndex = 0
    # TEST 8: Spielstand als JSON speichern und wieder laden.
    Save-Game $game
    $loadedGame = Load-Game
    Assert-True (($null -ne $loadedGame) -and $loadedGame.StationUnlocked) 'JSON-Spielstand kann gespeichert und wieder geladen werden'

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

    # TEST 13-14: Alle acht Module sind ueber ihre Manifeste geladen.
    # Die Manifeste haben wieder die offiziellen Modulnamen (z. B. Zug.psd1).
    # Geprueft wird trotzdem anhand des Ordners, damit auch verschachtelte Module passen.
    $manifestPfade = @(
        'Zug\Zug.psd1'
        'Anzeige\Anzeige.psd1'
        'Wirtschaft\Wirtschaft.psd1'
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

    # TEST 15: Drei PSD1-Datentabellen koennen als reine Daten gelesen werden.
    $datenDateien = @(
        'Strecke\Daten\OfflineStrecken.psd1'
        'Strecke\Daten\Gegnerformationen.psd1'
        'Wirtschaft\Daten\Wirtschaft.psd1'
    )

    foreach ($relativerPfad in $datenDateien) {
        $dateiPfad = Join-Path (Join-Path $PSScriptRoot 'Module') $relativerPfad
        $tabelle = Import-PowerShellDataFile -Path $dateiPfad -ErrorAction Stop
        Assert-True ($null -ne $tabelle -and $tabelle.Count -gt 0) ('Datentabelle lesbar: ' + $relativerPfad)
    }

    # Vier neue JSON-Tabellen werden mit ihren Schemas validiert.
    $jsonFiles = @(
        'Zug/Daten/Wagentypen.json'
        'Zug/Daten/Zugtypen.json'
        'Zug/Daten/Personengruppen.json'
        'Depot/Daten/Upgrades.json'
    )
    foreach ($relativePath in $jsonFiles) {
        $jsonPath = Join-Path (Join-Path $PSScriptRoot 'Module') $relativePath
        $schemaPath = [System.IO.Path]::ChangeExtension($jsonPath, '.schema.json')
        $json = Get-Content -LiteralPath $jsonPath -Raw -Encoding utf8
        Assert-True (Test-Json -Json $json -SchemaFile $schemaPath -ErrorAction Stop) `
            ('JSON-Werte und Schema gueltig: ' + $relativePath)
    }

    # TEST 16: Die bestehenden Wagen- und Evolution-Werte gelten weiterhin.
    $zweiteKlasse = Get-WagonDefinition 'Second'
    $ersteKlasse = Get-WagonDefinition 'First'
    Assert-True (
        ($zweiteKlasse.CapacityPerDeck -eq 40) -and
        ($ersteKlasse.CapacityPerDeck -eq 24) -and
        ((New-Wagon 'Second').Capacity -eq 40) -and
        ((New-Wagon 'First').Capacity -eq 24)
    ) 'Wagenvorlagen liefern die bisherigen Kapazitäten'

    # Bekannte Passagierwerte sichern auch die unveraenderten HP-/ATK-Formeln.
    $statsTrain = New-Train 'Wertetest' 'S' @(
        (New-Wagon 'Second' 1 20),
        (New-Wagon 'First' 1 20)
    )
    $stats = Get-Stats $statsTrain
    Assert-True (($stats.MaxHP -eq 66) -and ($stats.Attack -eq 28)) 'HP und Angriff bleiben unverändert'

    $trainForEvolution = New-Train 'Testzug' 'S' @((New-Wagon 'Second'))
    $evolution = Get-NextTrainEvolution $trainForEvolution
    Assert-True (
        $evolution.Available -and $evolution.Cost -eq 180 -and
        $evolution.NextCategory -eq 'IR' -and
        $evolution.NewName -eq 'InterRegio Helvetia'
    ) 'Zugtypen-Tabelle enthält die neue teurere Evolution'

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
    Assert-True ($enemyKinds -eq 'First,Second,Restaurant,First') 'Gegnerformationen bleiben unverändert'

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

    # TEST 20: Layout ohne Tabellenkoepfe und ohne verlorene Beschreibungen.
    # Die Format-Funktionen liefern Text zurueck, ohne die Konsole zu leeren.
    $menuOptions = @(
        [pscustomobject]@{
            Taste = '[1]'
            Artikel = '2. Klasse'
            Preis = 'CHF 45'
            Wirkung = 'Robuster Standardwagen: viele Passagiere, viel HP, wenig Schaden.'
        }
        [pscustomobject]@{
            Taste = '[7]'
            Artikel = 'Zug-Evolution'
            Preis = 'CHF 140'
            Wirkung = 'Doppelte Kapazität für geeignete Wagen ohne Werteverlust.'
        }
    )

    $wideMenu = @(Format-MenuOptions -Options $menuOptions -MaxWidth 120)
    $wideText = $wideMenu -join ' '

    Assert-True (
        ($wideMenu.Count -eq 2) -and
        ($wideMenu[0].StartsWith('    [1]')) -and
        ($wideMenu[1].StartsWith('    [7]')) -and
        ($wideText.Contains($menuOptions[0].Wirkung)) -and
        ($wideText.Contains($menuOptions[1].Wirkung)) -and
        (-not $wideText.Contains('Taste | Artikel'))
    ) 'Layout: vertraute [Taste]-Zeilen mit vollständiger Beschreibung'

    # Durch die gemeinsame WidthOptions-Liste bleiben die Spalten ueber
    # verschiedene Kategorien hinweg exakt gleich ausgerichtet.
    $singleFirst = @(Format-MenuOptions -Options @($menuOptions[0]) -WidthOptions $menuOptions -MaxWidth 120)
    $singleSecond = @(Format-MenuOptions -Options @($menuOptions[1]) -WidthOptions $menuOptions -MaxWidth 120)
    $firstDescriptionColumn = $singleFirst[0].IndexOf('Robuster Standardwagen')
    $secondDescriptionColumn = $singleSecond[0].IndexOf('Doppelte Kapazität')

    Assert-True (
        ($firstDescriptionColumn -gt 0) -and
        ($firstDescriptionColumn -eq $secondDescriptionColumn)
    ) 'Layout: Depot-Beschreibungen beginnen in derselben Spalte'

    # Exakte Fensterbreiten ohne Zeilenverlust testen: kompakt und breit.
    foreach ($testWidth in @(35, 45, 80, 120)) {
        $formattedMenu = @(Format-MenuOptions -Options $menuOptions -MaxWidth $testWidth)
        $formattedText = (($formattedMenu -join ' ') -replace '\s+', ' ')

        $descriptionsComplete = (
            ($formattedText -like '*Robuster Standardwagen:*') -and
            ($formattedText -like '*wenig Schaden.*') -and
            ($formattedText -like '*ohne Werteverlust.*')
        )
        $allLinesFit = (@($formattedMenu | Where-Object { $_.Length -gt $testWidth }).Count -eq 0)

        Assert-True ($descriptionsComplete -and $allLinesFit) (
            'Layout: Depot-Beschreibungen bei ' + $testWidth + ' Zeichen'
        )
    }

    # Statuszeilen behalten Beschriftungen und passen sich dem Fenster an.
    $statusLines = @(Format-InlineFields -Fields @(
        'HP 94/94', 'Angriff 32', 'Passagiere 54/64', 'Energie 6/6'
    ) -MaxWidth 35)

    Assert-True (
        ($statusLines.Count -gt 1) -and
        (@($statusLines | Where-Object { $_.Length -gt 35 }).Count -eq 0) -and
        (($statusLines -join ' ').Contains('Passagiere 54/64')) -and
        (($statusLines -join ' ').Contains('Energie 6/6'))
    ) 'Layout: Statusfelder werden ohne Abschneiden umgebrochen'

    # Wagen sollen in jeder Zeile dieselben Spaltenanfange haben.
    $wagonTestRows = @(
        [pscustomobject]@{ Number = 1; Name = '2. Klasse'; Passengers = '34/40'; Status = 'aktiv'; Repair = '' }
        [pscustomobject]@{ Number = 2; Name = 'Restaurant'; Passengers = '0/0'; Status = 'aktiv'; Repair = '' }
        [pscustomobject]@{ Number = 3; Name = '1. Klasse'; Passengers = '20/24'; Status = 'ENTGLEIST'; Repair = 'Wiederanhängen 1/2 Aktionen' }
    )

    $wideWagons = @(Format-WagonRows -Rows $wagonTestRows -MaxWidth 110)
    $widePassengerColumns = @(
        $wideWagons | Where-Object { $_ -like '    Wagen *' } | ForEach-Object { $_.IndexOf('Passagiere') }
    )
    Assert-True (
        ($widePassengerColumns.Count -eq 3) -and
        ($widePassengerColumns[0] -eq $widePassengerColumns[1]) -and
        ($widePassengerColumns[1] -eq $widePassengerColumns[2])
    ) 'Layout: Alle Wagen haben identische Spaltenpositionen'

    $narrowWagons = @(Format-WagonRows -Rows $wagonTestRows -MaxWidth 35)
    Assert-True (
        (@($narrowWagons | Where-Object { $_.Length -gt 35 }).Count -eq 0) -and
        ((($narrowWagons -join ' ') -replace '\s+', ' ') -like '*Wiederanhängen 1/2 Aktionen*')
    ) 'Layout: Wagen und Reparaturfortschritt bleiben schmal lesbar'

    $singleOption = @(Format-SimpleMenuOption -Key '7' -Description (
        'Eine ausführliche Beschreibung, die auch in einem kleinen Fenster lesbar bleibt.'
    ) -MaxWidth 35)

    Assert-True (
        ($singleOption.Count -gt 1) -and
        ($singleOption[0].StartsWith('    [7]')) -and
        (@($singleOption | Where-Object { $_.Length -gt 35 }).Count -eq 0) -and
        (($singleOption -join ' ') -like '*lesbar bleibt.*')
    ) 'Layout: Einzeloptionen werden ohne Abschneiden umgebrochen'

    # Zusatzregressionen in eigener Datei; die bisherigen Tests bleiben erhalten.
    Run-RegressionTests
    Run-BuilderAndHealthTests
    Run-JourneyAndFormationTests
    Run-GameplayQualityTests
    Run-EconomyAndAbilitiesTests
    Run-UsabilityTests
    Run-PowerShell76Tests
    Run-HandbookTests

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

# ---------- Noninteractive mechanic demonstration (v0.12) ----------
# Demo verwendet die echten Spielmodule, nicht eine zweite Modellimplementation.
# Alle Zufallsentscheidungen mit Testwerten werden explizit vorgegeben.
function Assert-Demo([bool]$Condition, [string]$Description) {
    if (-not $Condition) { throw ('DEMO NICHT MEHR AKTUELL: ' + $Description) }
    Say ('    [OK] ' + $Description)
}

function Run-Demo {
    Show-Section 'SBB JRPG v0.13.2 - SPIELREGEL-DEMO (OFFLINE)'
    Say '    Keine Spielereingaben, keine Internetverbindung.'
    Say '    Das Demo prüft neue Wirtschaft und Wagenfähigkeiten, keine echten UI-Klicks.'
    $game = New-Game (Offline-Route)

    Show-Subsection '1/8: Spielerzug und Grundwerte'
    Show-QuickTrainSummary $game.Player
    $attackBefore = (Get-Stats $game.Player).Attack
    [void](Deal-Damage $game.Player 10)
    Assert-Demo ((Get-Stats $game.Player).Attack -eq $attackBefore) `
        '10 HP Schaden verändern den Angriff nicht'

    Show-Subsection '2/8: Einkaufen und Warenbestand'
    $basePrice = Get-ShopPrice $game 'Second' 45
    $stockBefore = Get-ShopStock $game 'Second'
    Complete-MarketPurchase $game 'Second'
    $currentPrice = Get-ShopPrice $game 'Second' 45
    Say ('    2. Klasse: CHF {0} -> CHF {1}' -f $basePrice, $currentPrice)
    Say ('    Warenbestand: {0} -> {1}' -f $stockBefore, (Get-ShopStock $game 'Second'))
    Assert-Demo (($currentPrice -gt $basePrice) -and
        ((Get-ShopStock $game 'Second') -eq ($stockBefore - 1))) `
        'Kauf erhöht Nachfragepreis und reduziert Lieferbestand'

    Show-Subsection '3/8: Wagenfähigkeit statt gekaufter Personen-Items'
    $actor = New-Train 'Fähigkeitstest' 'S' @(
        (New-Wagon 'First' 1 20), (New-Wagon 'Second' 1 12)
    ) $true
    $opponent = New-Train 'Gegner' 'S' @(
        (New-Wagon 'First' 1 12), (New-Wagon 'Second' 1 20)
    ) $true
    $vip = Invoke-WagonAbility $actor $opponent 'V'
    Say ('    ' + $vip.Message)
    Assert-Demo ($vip.Success -and $actor.VIPAbilityCooldown -eq 3 -and
        $actor.VIPBoostAttacks -eq 2) 'VIP: 20% Transfer, 2 verstärkte Angriffe, Cooldown'
    $chaos = Invoke-WagonAbility $actor $opponent 'S'
    Say ('    ' + $chaos.Message)
    Assert-Demo ($chaos.Success -and $opponent.FirstClassDisruptionAttacks -eq 2) `
        'Klassenchaos: ungültige Tickets und gegnerischer Malus'

    Show-Subsection '4/8: Marktbeute und Nachfrage senken'
    $game.Economy.Demand.First = 5
    for ($i = 0; $i -lt 7; $i++) { [void](Roll-MarketLoot $game 100 50) }
    $loot = Roll-MarketLoot $game 100 50
    $used = Use-MarketCooling $game 'Einzel' 'First'
    Assert-Demo (($loot -eq 'Nachschublieferung') -and $used -and
        ($game.Economy.Demand.First -eq 2)) `
        'Garantierte 8. Beute reduziert Erstklasse-Nachfrage 5 -> 2'

    Show-Subsection '5/8: Lieferantenvertrag'
    $contractGame = New-Game (Offline-Route)
    $accepted = Start-SupplierContract $contractGame 'Ersatzteile'
    $performance = New-PerformanceRecord $contractGame (New-Enemy $contractGame)
    $firstResult = Update-SupplierContract $contractGame $true $performance
    $secondResult = Update-SupplierContract $contractGame $true $performance
    Say ('    ' + $firstResult)
    Say ('    ' + $secondResult)
    Assert-Demo ($accepted -and $contractGame.Economy.ActiveBenefit.RemainingPurchases -eq 3) `
        '2 qualifizierte Siege erzeugen 3 Rabattkäufe'

    Show-Subsection '6/8: Regionalboss und Freischaltung'
    Assert-Demo (-not (Get-BossUnlocked $game)) 'Boss am Start noch gesperrt'
    $game.Level = 2
    $game.Wins = 3
    Assert-Demo (Get-BossUnlocked $game) 'Boss ab Stufe 2 und 3 Siegen herausforderbar'

    Show-Subsection '7/8: Speichern und Laden'
    $game.TutorialSeen = $true
    Save-Game $game
    $loaded = Load-Game
    Assert-Demo (($null -ne $loaded) -and $loaded.TutorialSeen -and
        ($loaded.Economy.Demand.First -eq 2) -and $loaded.Level -eq 2 -and
        ($loaded.Wins -eq 3)) 'Save sichert Wirtschaft, Progression und Tutorialstatus'
    Say ''
    Show-Subsection '8/8: Spielhandbuch und zentrale Texte'
    $chapters = @(Get-GameGuideChapters)
    $anzeige = Get-Module Anzeige | Select-Object -First 1
    $guide = & $anzeige {
        $root = Get-GameGuideNode 'Bibliothek'
        foreach ($id in $root.Kinder) {
            (Get-GameGuideNode ('Bibliothek/' + $id)).Titel
        }
    }
    foreach ($title in $guide) { Say ('    ' + $title) }
    Assert-Demo ($guide.Count -eq 3 -and $chapters.Count -ge 11) 'Spielhandbuch mit drei Büchern ist ohne Benutzereingaben abrufbar'
    $navigationOk = & $anzeige {
        $path = Get-GameGuideStartPath 'Kampf'
        ((Get-GameGuideNextPath $path '0') -eq 'Bibliothek/Kampfbuch') -and
        ((Get-GameGuideNextPath $path 'Q') -eq '')
    }
    Assert-Demo $navigationOk 'Kontextnavigation: zurück zum Buch oder direkt schliessen'
    Assert-Demo ((Get-WagonDefinition 'Second').Name -eq (Get-GameText 'DatenWagentypen.SecondName')) 'Wagentext stammt aus der Sprachdatei'
    Say ''
    Say ('Demo-Spielstand: ' + (Get-SaveFile))
    Say 'Demo bestanden. Native UI-/Klickabläufe werden durch -Demo nicht getestet.'
}

# ---------- Test runner ----------
# Beim Start ohne Parameter (z. B. ueber 'Mit PowerShell ausfuehren') bleibt
# das Fenster nach den Tests offen, damit Ergebnisse und Fehler lesbar sind.
# Explizite -SelfTest- und -Demo-Aufrufe bleiben fuer automatische Tests
# ohne Warteschleife nutzbar.
$pauseAfterTests = (-not $SelfTest.IsPresent) -and (-not $Demo.IsPresent)
$testsFailed = $false

try {
    if ($Demo) {
        Run-Demo
    }
    else {
        Run-SelfTest
    }
}
catch {
    Write-Host ('TEST-FEHLER: ' + $_.Exception.Message) -ForegroundColor Red
    Write-Host ('Ort: ' + $_.ScriptStackTrace) -ForegroundColor DarkGray
    $testsFailed = $true
}
finally {
    if ($pauseAfterTests) {
        Write-Host ''
        [void](Read-Host 'Tests beendet. Mit Enter Fenster schliessen')
    }
}

if ($testsFailed) {
    exit 1
}
