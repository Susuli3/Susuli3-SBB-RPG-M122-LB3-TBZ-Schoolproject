#requires -Version 7.6
<#
Regression.ps1 - Zusatztests fuer die v0.6-Architektur.

Wird vom vorhandenen -SelfTest geladen und niemals beim normalen Spielen.
Jeder Speichertest verwendet einen eigenen temporaeren Ordner. Spieler-Saves
werden nicht beruehrt, auch wenn ein Test fehlschlaegt.
#>

function Run-RegressionTests {
    Show-Subsection 'REGRESSIONSTESTS V0.8.2'

    # Syntax und UTF-8 werden in Projektstruktur.ps1 gemeinsam geprüft.
    # Prüfe den Vertrag für jede Wagenart mit einem frischen Markt.
    $wagonTypes = @('Second','First','Restaurant')
    foreach ($key in 1..3) {
        $kind = $wagonTypes[$key - 1]
        $shopGame = New-Game (Get-OfflineRoute)
        $buyer = $shopGame.Player
        $stock = Get-ShopStock $shopGame $kind
        $count = @($buyer.OwnedWagons).Count
        $price = Get-ShopPrice $shopGame $kind ([int](Get-WagonDefinition $kind).Price)
        $buyer.Money = $price - 1
        $result = Invoke-ShopPurchase $shopGame "$key"
        Assert-True (
            -not $result.Success -and $buyer.Money -eq ($price - 1) -and
            (Get-ShopStock $shopGame $kind) -eq $stock -and @($buyer.OwnedWagons).Count -eq $count
        ) "Wagen $kind – ein Franken fehlt, Bestand und Geld bleiben gleich"

        $buyer.Money = $price
        $result = Invoke-ShopPurchase $shopGame "$key"
        Assert-True (
            $result.Success -and $buyer.Money -eq 0 -and
            (Get-ShopStock $shopGame $kind) -eq ($stock - 1) -and
            @($buyer.OwnedWagons).Count -eq ($count + 1) -and $buyer.OwnedWagons[-1].Kind -eq $kind
        ) "Wagen $kind – exakter Preis, genau ein Wagen im Lager ergänzt"

        $shopGame.Economy.Stock.$kind = 0
        $buyer.Money = 5000
        $result = Invoke-ShopPurchase $shopGame "$key"
        Assert-True (
            -not $result.Success -and $result.Message -match 'ausverkauft' -and
            $buyer.Money -eq 5000 -and @($buyer.OwnedWagons).Count -eq ($count + 1)
        ) "Wagen $kind – ausverkauft, keine Abbuchung"
    }

    # Fruehspiel-Balance: Spieler und alte Funktionsaufrufe bleiben bei 100%,
    # nur gegnerische Rundenangriffe erhalten die Stufen-Skalierung.
    $balanceGame = New-Game (Get-OfflineRoute)
    $balanceEnemy = New-Enemy $balanceGame
    $enemyAttack = (Get-Stats $balanceEnemy).Attack

    $fullyPoweredGame = New-Game (Get-OfflineRoute)
    $fullAttackMessage = Invoke-TrainAttack $balanceEnemy `
        $fullyPoweredGame.Player $fullyPoweredGame.Route.Stages[0]
    $fullDamage = [int]([regex]::Match($fullAttackMessage, '(\d+) HP Schaden').Groups[1].Value)
    Assert-True ($fullDamage -le $enemyAttack -and $fullDamage -ge 0) `
        'Kampf: Alte Angriffsfunktion bleibt ohne Zusatzparameter verwendbar'

    $levelOneGame = New-Game (Get-OfflineRoute)
    $levelOneAttackMessage = Invoke-TrainAttack $balanceEnemy `
        $levelOneGame.Player $levelOneGame.Route.Stages[0] 55
    $levelOneDamage = [int]([regex]::Match($levelOneAttackMessage, '(\d+) HP Schaden').Groups[1].Value)
    $levelOnePower = [Math]::Max(1, [int][Math]::Floor($enemyAttack * 0.55))
    Assert-True ($levelOneDamage -le $levelOnePower -and $levelOneDamage -ge 0) `
        'Kampf: Stufe 1 begrenzt normale Gegnerangriffe auf 55% Angriffskraft'

    # Der Spieler greift weiterhin mit 100% seines Angriffswerts an.
    $playerGame = New-Game (Get-OfflineRoute)
    $playerAttack = (Get-Stats $playerGame.Player).Attack
    $playerMessage = Invoke-TrainAttack $playerGame.Player `
        (New-Enemy $playerGame) $playerGame.Route.Stages[0]
    $playerDamage = [int]([regex]::Match($playerMessage, '(\d+) HP Schaden').Groups[1].Value)
    Assert-True ($playerDamage -le $playerAttack -and $playerDamage -ge 0) `
        'Kampf: Spielerangriff bleibt von der Gegner-Skalierung unberuehrt'

    # Das Speicher-Modul migriert alte Wagen ohne eigenes HP-Feld.
    # Dazu muss Zug diese Funktion fuer den Modulaufruf bereitstellen.
    $wagonHealthCommand = Get-Command -Name 'Initialize-WagonHealth' `
        -CommandType Function -ErrorAction SilentlyContinue
    Assert-True ($null -ne $wagonHealthCommand) (
        'Modulvertrag: Wagen-HP-Initialisierung ist für Spielstandmigration exportiert'
    )

    # Das neue Ergebnisobjekt muss Gameplay-Entscheidungen ohne Textvergleich erlauben.
    $stationGame = New-Game (Get-OfflineRoute)
    $stationGame.StationUnlocked = $true
    $stationGame.Battle = [pscustomobject]@{
        Enemy = (New-Enemy $stationGame)
        Turn = 1
        TurnStarted = 0
        BattleLog = @()
    }

    $retiredStationAction = Invoke-StationAction $stationGame 'E'
    Assert-True (-not $retiredStationAction.ConsumesTurn) 'Bahnhof: entfernte Energieaktion verbraucht keinen Zug'
    $stationSuccess = Invoke-StationAction $stationGame 'P'
    Assert-True (
        $stationSuccess.Success -and
        $stationSuccess.ConsumesTurn -and
        ($stationSuccess.Message -like 'Bahnhof:*') -and
        ($stationGame.Player.LastStationTurn -eq 1)
    ) 'Bahnhof: Erfolg und Spielzugverbrauch sind strukturierte Werte'

    $stationGame.Battle.Turn = 2
    $stationBlocked = Invoke-StationAction $stationGame 'P'
    Assert-True (
        (-not $stationBlocked.Success) -and
        (-not $stationBlocked.ConsumesTurn) -and
        ($stationGame.Player.LastStationTurn -eq 1)
    ) 'Bahnhof: Gesperrte Aktion verbraucht keinen Zug'

    $itemGame = New-Game (Get-OfflineRoute)
    $itemGame.Player.SchoolGroups = 1
    $passengersBefore = [int]$itemGame.Player.Wagons[0].Passengers

    $itemSuccess = Invoke-PassengerItemAction $itemGame.Player 'S'
    Assert-True (
        $itemSuccess.Success -and
        $itemSuccess.ConsumesTurn -and
        ($itemGame.Player.SchoolGroups -eq 0) -and
        ($itemGame.Player.Wagons[0].Passengers -eq ($passengersBefore + 6))
    ) 'Personengruppe: Erfolgreiche Verwendung ist ein strukturierter Spielzug'

    $itemBlocked = Invoke-PassengerItemAction $itemGame.Player 'S'
    Assert-True (
        (-not $itemBlocked.Success) -and
        (-not $itemBlocked.ConsumesTurn) -and
        ($itemGame.Player.SchoolGroups -eq 0)
    ) 'Personengruppe: Fehlender Gegenstand verbraucht keinen Zug'

    # Die bisherige Schnittstelle bleibt erhalten, falls andere Aufrufer
    # noch eine Zeichenkette statt eines Ergebnisobjekts erwarten.
    $legacyGame = New-Game (Get-OfflineRoute)
    $legacyGame.Player.VIPGroups = 1
    $legacyMessage = Use-PassengerItem $legacyGame.Player 'V'
    Assert-True (
        ($legacyMessage -is [string]) -and
        $legacyMessage.StartsWith('Personen-Item:')
    ) 'Personengruppe: Alte Text-Schnittstelle bleibt kompatibel'

    # Daten aus einer einzigen Quelle statt hartcodierter Anzeigetexte.
    $wagonDefinition = Get-WagonDefinition 'Second'
    $wagon = New-Wagon 'Second' 1 20
    Assert-True (
        ((Get-WagonEffectText $wagon) -eq $wagonDefinition.EffectDescription) -and
        ($wagonDefinition.ShopDescription -like 'Robuster Standardwagen:*')
    ) 'Wagen: Anzeige und Depot haben gemeinsame Datendefinitionen'

    # Interne Funktionen sollen nicht als API fuer die CLI sichtbar sein.
    $privateFunction = Get-Command -Name 'Test-SaveGameStructure' -ErrorAction SilentlyContinue
    Assert-True ($null -eq $privateFunction) 'Modulschnittstellen: Speicher-Hilfsfunktion bleibt privat'

    # Alle Speichertests arbeiten in einem isolierten temporaeren Verzeichnis.
    $originalSavePath = Get-SaveFile
    $testFolder = Join-Path ([System.IO.Path]::GetTempPath()) (
        'SBB-JRPG-v0.6-' + [guid]::NewGuid().ToString('N')
    )
    New-Item -ItemType Directory -Path $testFolder -Force | Out-Null

    try {
        # Regression fuer den Fehler aus v0.6: Die erste Speicherung benutzt
        # File.Move, alle folgenden muessen auch ueber File.Replace funktionieren.
        # Gleichzeitig pruefen wir, dass Etappenfortschritt nicht auf dem
        # Zustand der ersten Speicherung stehen bleibt.
        $repeatedSavePath = Join-Path $testFolder 'repeated.json'
        Set-SaveFile $repeatedSavePath

        $repeatedGame = New-Game (Get-OfflineRoute)
        $repeatedGame.InRun = $true
        $allRepeatedSavesValid = $true
        $numberOfStages = @($repeatedGame.Route.Stages).Count

        for ($iteration = 0; $iteration -lt 5; $iteration++) {
            $repeatedGame.Player.Money = 200 + $iteration
            $repeatedGame.StageIndex = $iteration % $numberOfStages
            Save-Game $repeatedGame

            $reloaded = Load-Game
            if ($null -eq $reloaded -or
                $reloaded.Player.Money -ne $repeatedGame.Player.Money -or
                $reloaded.StageIndex -ne $repeatedGame.StageIndex -or
                -not $reloaded.InRun) {
                $allRepeatedSavesValid = $false
                break
            }
        }

        Assert-True $allRepeatedSavesValid (
            'Speichern: Fünf aufeinanderfolgende Autosaves behalten Geld und Etappenfortschritt'
        )

        # Nach fuenf Speicherungen: 204 ist aktuell, 203/202/201 sind Backups.
        $backupValues = @(203, 202, 201)
        $backupRotationWorks = $true
        for ($number = 1; $number -le 3; $number++) {
            $backupPath = Join-Path $testFolder (
                'backups\repeated.backup' + $number + '.json'
            )
            if (-not (Test-Path -LiteralPath $backupPath -PathType Leaf)) {
                $backupRotationWorks = $false
                break
            }

            $backupContent = Get-Content -LiteralPath $backupPath -Raw -Encoding UTF8 |
                ConvertFrom-Json -ErrorAction Stop
            if ($backupContent.Player.Money -ne $backupValues[$number - 1]) {
                $backupRotationWorks = $false
                break
            }
        }
        Assert-True $backupRotationWorks 'Speichern: Drei Backup-Versionen rotieren korrekt'

        $temporaryFiles = @(Get-ChildItem -LiteralPath $testFolder -File |
            Where-Object { $_.Name -like 'repeated.json.*' })
        Assert-True ($temporaryFiles.Count -eq 0) (
            'Speichern: Temporäre Austauschdateien werden entfernt'
        )

        # Die übrigen Tests benutzen weiterhin einen eigenen Dateinamen.
        $testSavePath = Join-Path $testFolder 'regression.json'
        Set-SaveFile $testSavePath

        $saveGame = New-Game (Get-OfflineRoute)
        $saveGame.Player.Money = 234
        Save-Game $saveGame
        $saveGame.Player.Money = 345
        Save-Game $saveGame

        $loadedGame = Load-Game
        Assert-True (
            ($loadedGame.Player.Money -eq 345) -and
            (Test-Path -LiteralPath (Join-Path $testFolder 'backups\regression.backup1.json'))
        ) 'Speichern: Aktueller Spielstand und Backup 1 stimmen'

        # JSON-Schreibfehler simulieren: Das gueltige Backup muss erhalten bleiben.
        Write-GameMessage '    [TEST] Erwarteter Lesefehler: Beschaedigtes JSON, danach Backup-Wiederherstellung.'
        [System.IO.File]::WriteAllText($testSavePath, '{ unvollstaendiges JSON')
        $recovered = Load-Game
        Assert-True (
            ($null -ne $recovered) -and
            ($recovered.Player.Money -eq 234)
        ) 'Wiederherstellung: Backup 1 wird nach JSON-Schaden geladen'

        # Auch bei einer neuen Speicherung darf das kaputte Hauptfile das
        # letzte gesunde Backup nicht ueberschreiben.
        $recovered.Player.Money = 456
        Write-GameMessage '    [TEST] Erwartete Warnung: Beschädigte Hauptdatei nicht in die Sicherung übernehmen.'
        Save-Game $recovered
        $healthyBackup = Join-Path $testFolder 'backups\regression.backup1.json'
        $backupGame = Get-Content -LiteralPath $healthyBackup -Raw -Encoding UTF8 |
            ConvertFrom-Json -ErrorAction Stop
        Assert-True (
            ($backupGame.Player.Money -eq 234) -and
            ((Load-Game).Player.Money -eq 456)
        ) 'Wiederherstellung: Ein beschaedigtes Hauptfile wird nicht als Backup gesichert'

        # Eine unvollstaendige Eingabestruktur darf den vorhandenen
        # gueltigen Spielstand nicht zerstoeren.
        $invalidGame = New-Game (Get-OfflineRoute)
        $invalidGame.Route = [pscustomobject]@{ Source = 'Kaputt' }
        $writeWasRejected = $false
        try {
            Save-Game $invalidGame
        }
        catch {
            $writeWasRejected = $true
        }

        Assert-True (
            $writeWasRejected -and
            ((Load-Game).Player.Money -eq 456)
        ) 'Speichern: Ungültige Spielstruktur ersetzt keine gültige Datei'

        # Liegt nur das Backup vor, darf ein bestehender Slot wieder geladen
        # werden, ohne dass ein neuer Spielstand erstellt werden muss.
        Write-GameMessage '    [TEST] Hauptdatei absichtlich entfernt: Wiederherstellung aus Backup.'
        Remove-Item -LiteralPath $testSavePath -Force
        $recoveredWithoutMain = Load-Game
        Assert-True (
            ($null -ne $recoveredWithoutMain) -and
            ($recoveredWithoutMain.Player.Money -eq 234)
        ) 'Wiederherstellung: Laden funktioniert auch ohne Hauptdatei'
    }
    finally {
        if (-not [string]::IsNullOrWhiteSpace($originalSavePath)) {
            Set-SaveFile $originalSavePath
        }
        Remove-Item -LiteralPath $testFolder -Recurse -Force -ErrorAction SilentlyContinue
    }
}
