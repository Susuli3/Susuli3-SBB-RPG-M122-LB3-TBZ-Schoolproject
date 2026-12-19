#requires -Version 7.6
# Native Tests für unterbrochene Runden, strukturierte Ergebnisse und Eingaben.
function Run-BattlePhaseTests {
    Show-Subsection 'KAMPFPHASEN UND AKTIONEN V0.19'
    $previousSavePath = Get-SaveFile
    $temporaryDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ('SBB-JRPG-Phasen-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $temporaryDirectory -Force | Out-Null
    try {
        Set-SaveFile (Join-Path $temporaryDirectory 'phases.json')
        $game = New-Game (Get-OfflineRoute)
        Start-Battle $game
        Assert-True ($game.Battle.Phase -eq 'RoundStart') 'Kampfbeginn speichert RoundStart'
        Initialize-BattleRound $game
        $game = Load-Game
        Assert-True ($game.Battle.Phase -eq 'AwaitingPlayer' -and $game.Battle.TurnStarted -eq 1) 'Rundenbeginn nach Laden abgeschlossen'
        $game.Player.Food = 0
        Save-Game $game
        $beforeRejectedAction = ConvertTo-Json $game -Depth 24 -Compress
        $rejectedAction = Submit-BattlePlayerAction -GameState $game -Action Eat
        Assert-True (-not $rejectedAction.Success -and -not $rejectedAction.ConsumesTurn -and
            ((ConvertTo-Json $game -Depth 24 -Compress) -eq $beforeRejectedAction)) 'Ungültige Aktion verändert keinen Zustand'
        $result = Submit-BattlePlayerAction -GameState $game -Action Defend
        Assert-True ($result.Success -and $result.ConsumesTurn -and $result.Actor -eq 'Player' -and
            $result.Action -eq 'Defend' -and $game.Battle.Phase -eq 'EnemyPending') 'Spieleraktion liefert ein strukturiertes Ergebnis'
        $game = Load-Game
        Assert-True ($game.Battle.Phase -eq 'EnemyPending' -and $game.Player.Guard) 'Spielerzug und ausstehender Gegnerzug zusammen gespeichert'
        $duplicateRejected = $false
        try { [void](Submit-BattlePlayerAction -GameState $game -Action Attack) } catch { $duplicateRejected = $true }
        Assert-True $duplicateRejected 'Kein zweiter Spielerzug bei EnemyPending'
        $enemyResult = Invoke-PendingEnemyTurn -GameState $game -DecisionRoll 100
        Assert-True ($enemyResult.Actor -eq 'Enemy' -and $enemyResult.Action -eq 'Attack' -and $enemyResult.ConsumesTurn) 'Gegnerentscheidung deterministisch prüfbar'
        $game = Load-Game
        Assert-True ($game.Battle.Phase -eq 'RoundEnd' -and -not $game.Player.Guard) 'Gegnerzug wird vor der Anzeige gespeichert'
        $duplicateRejected = $false
        try { [void](Invoke-PendingEnemyTurn -GameState $game -DecisionRoll 100) } catch { $duplicateRejected = $true }
        Assert-True $duplicateRejected 'Kein doppelter Gegnerzug bei RoundEnd'
        [void](Complete-BattleRound $game)
        $game = Load-Game
        Assert-True ($game.Battle.Turn -eq 2 -and $game.Battle.Phase -eq 'RoundStart') 'Rundenfortschritt genau einmal gespeichert'
        Initialize-BattleRound $game
        Assert-True ($game.Battle.TurnStarted -eq 2 -and $game.Battle.Phase -eq 'AwaitingPlayer') 'Nächste Runde beginnt korrekt'
        $duplicateRejected = $false
        try { Initialize-BattleRound $game } catch { $duplicateRejected = $true }
        Assert-True $duplicateRejected 'Ressourcen können nicht zweimal initialisiert werden'

        # Migration: das bisherige TurnStarted-Verhalten bleibt für alte Saves erhalten.
        $game.Battle.PSObject.Properties.Remove('Phase')
        Save-Game $game
        $game = Load-Game
        Assert-True ($game.Battle.Phase -eq 'AwaitingPlayer') 'Altspielstand mit gestarteter Runde bleibt kompatibel'
        $game.Battle.PSObject.Properties.Remove('Phase')
        $game.Battle.TurnStarted = 1
        Save-Game $game
        $game = Load-Game
        Assert-True ($game.Battle.Phase -eq 'RoundStart') 'Altspielstand vor Rundenbeginn bleibt kompatibel'
        $game.Battle.Phase = 'InvalidPhase'
        $invalidRejected = $false
        try { Save-Game $game } catch { $invalidRejected = $true }
        Assert-True ($invalidRejected -and (Load-Game).Battle.Phase -eq 'RoundStart') 'Ungültige Phase überschreibt keinen gültigen Save'

        # Lethaler Spielerzug: kein Gegnerzug, genau eine Abrechnung nach Neustart.
        $lethalGame = New-Game (Get-OfflineRoute)
        Start-Battle $lethalGame
        Initialize-BattleRound $lethalGame
        # Set-TrainHealth verteilt die 1 HP deterministisch; die übrigen Wagen
        # werden explizit deaktiviert, damit nur das Ziel mit 1 HP aktiv bleibt.
        for ($wagonIndex = 1; $wagonIndex -lt @($lethalGame.Battle.Enemy.Wagons).Count; $wagonIndex++) {
            [void](Derail-Wagon $lethalGame.Battle.Enemy $wagonIndex)
        }
        Set-TrainHealth $lethalGame.Battle.Enemy 1
        $lethalResult = Submit-BattlePlayerAction -GameState $lethalGame -Action Attack
        $lethalGame = Load-Game
        Assert-True ($lethalResult.ConsumesTurn -and $lethalGame.Battle.Phase -eq 'Completed' -and $lethalGame.Battle.Enemy.HP -eq 0) 'Letzter Treffer speichert Completed statt EnemyPending'
        Complete-Battle $lethalGame
        $lethalGame = Load-Game
        $moneyAfterSettlement = $lethalGame.Player.Money
        $winsAfterSettlement = $lethalGame.Wins
        Complete-Battle $lethalGame
        Assert-True ($null -eq $lethalGame.Battle -and $lethalGame.Wins -eq $winsAfterSettlement -and $lethalGame.Player.Money -eq $moneyAfterSettlement) 'Abrechnung nach Laden kann nicht doppelt erfolgen'
    }
    finally {
        Set-SaveFile $previousSavePath
        Remove-Item -LiteralPath $temporaryDirectory -Recurse -Force -ErrorAction SilentlyContinue
    }
    foreach ($invalidInput in @('', '0', '-1', '1.5', '3', '9999999999999999999999999999')) {
        Assert-True ((ConvertTo-SelectionIndex -Text $invalidInput -Count 2) -eq -1) ('Eingabe sicher abgewiesen: ' + $invalidInput)
    }
    Assert-True ((ConvertTo-SelectionIndex -Text '2' -Count 2) -eq 1) 'Letzter gültiger Index'
    $damageTestGame = New-Game (Get-OfflineRoute)
    $firstTarget = New-Game (Get-OfflineRoute)
    $secondTarget = New-Game (Get-OfflineRoute)
    $firstAttack = Invoke-TrainAttack -Attacker $damageTestGame.Player -Victim $firstTarget.Player -Stage $damageTestGame.Route.Stages[0] -DamageRoll 80
    $secondAttack = Invoke-TrainAttack -Attacker $damageTestGame.Player -Victim $secondTarget.Player -Stage $damageTestGame.Route.Stages[0] -DamageRoll 80
    Assert-True ($firstAttack -eq $secondAttack -and $firstTarget.Player.HP -eq $secondTarget.Player.HP) 'Gleicher Schadenswurf liefert gleiches Resultat'
    $shopGame = New-Game (Get-OfflineRoute)
    $shopGame.Player.Money = 0
    $beforePurchase = ConvertTo-Json $shopGame -Depth 24 -Compress
    $purchase = Invoke-ShopPurchase -Game $shopGame -ProductKey '1'
    Assert-True (-not $purchase.Success -and ((ConvertTo-Json $shopGame -Depth 24 -Compress) -eq $beforePurchase)) 'Abgelehnter Kauf verändert keine Werte'
    $shopGame.Player.Money = 100000
    $inventoryBefore = @($shopGame.Player.OwnedWagons).Count
    $purchase = Invoke-ShopPurchase -Game $shopGame -ProductKey '1'
    Assert-True ($purchase.Success -and @($shopGame.Player.OwnedWagons).Count -eq ($inventoryBefore + 1) -and $shopGame.Player.Money -lt 100000) 'Kaufregel fügt einen Wagen hinzu und zieht Geld ab'
}
