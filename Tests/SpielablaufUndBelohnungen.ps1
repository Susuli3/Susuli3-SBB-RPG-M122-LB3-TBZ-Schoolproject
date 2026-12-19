#requires -Version 7.6
<#
SpielablaufUndBelohnungen.ps1 - Regressionstests für Kampfergebnisse

Prüft die echten Regeln und JSON-Saves ohne interaktive Eingaben.
Die Tests nutzen einen eigenen Temp-Ordner und verändern keine Spielersaves.
#>

function Run-GameplayQualityTests {
    Show-Subsection 'REGRESSIONSTESTS V0.10 - KAMPFERGEBNIS UND SPIELSTAND'

    $previousSavePath = Get-SaveFile
    $testDirectory = Join-Path ([System.IO.Path]::GetTempPath()) (
        'SBB-JRPG-Belohnungen-' + [guid]::NewGuid().ToString('N')
    )
    New-Item -ItemType Directory -Path $testDirectory -Force | Out-Null

    try {
        Set-SaveFile (Join-Path $testDirectory 'belohnungen.json')

        # Die Anzeige arbeitet nach Initialize-BattleTurn mit aktuellen Ressourcen.
        $roundGame = New-Game (Get-OfflineRoute)
        $roundGame.Player.Food = 0
        $roundGame.Player.InspectorCooldown = 2
        Initialize-BattleTurn $roundGame
        Assert-True (
            ($roundGame.Player.Food -eq 1) -and
            ($roundGame.Player.InspectorCooldown -eq 1) -and
            (@($roundGame.EventLog).Count -gt 0)
        ) 'Rundenstart: Essen, Cooldown und Ereignislog aktualisiert'

        $roundGame.Player.Food = 5
        $logCount = @($roundGame.EventLog).Count
        Initialize-BattleTurn $roundGame
        Assert-True (
            ($roundGame.Player.Food -eq 5) -and
            (@($roundGame.EventLog).Count -eq $logCount)
        ) 'Rundenstart: Kein falscher Essensbonus bei vollem Vorrat'

        # Einen vollständigen Sieg simulieren, ohne Zufall oder Eingaben.
        $victoryGame = New-Game (Get-OfflineRoute)
        $enemy = New-Enemy $victoryGame
        $victoryGame.Battle = [pscustomobject]@{
            Enemy       = $enemy
            Turn        = 3
            TurnStarted = 3
            BattleLog   = @()
        }
        [void](Update-SaveSchema $victoryGame)
        $expectedVictory = Get-BattleSettlement $victoryGame $true
        $expectedMoney = [int]$victoryGame.Player.Money + [int]$expectedVictory.Money
        $expectedXP = [int]$expectedVictory.XP
        Set-TrainHealth $enemy 0
        Complete-Battle $victoryGame

        Assert-True (
            ($victoryGame.Player.Money -eq $expectedMoney) -and
            ($victoryGame.XP -eq $expectedXP) -and
            ($victoryGame.Wins -eq 1) -and
            ($null -eq $victoryGame.Battle)
        ) 'Sieg: leistungsabhängige CHF und XP sowie ein Sieg werden gutgeschrieben'

        $reloadedVictory = Load-Game
        Assert-True (
            ($reloadedVictory.Player.Money -eq $expectedMoney) -and
            ($reloadedVictory.XP -eq $expectedXP) -and
            ($reloadedVictory.Wins -eq 1) -and
            ($null -eq $reloadedVictory.Battle)
        ) 'Sieg: Belohnungen bleiben im JSON-Spielstand erhalten'

        # Die Kampfabrechnung darf nicht versehentlich zweimal erfolgen.
        Complete-Battle $victoryGame
        Assert-True (
            ($victoryGame.Player.Money -eq $expectedMoney) -and
            ($victoryGame.XP -eq $expectedXP) -and
            ($victoryGame.Wins -eq 1)
        ) 'Sieg: Mehrfaches Abschliessen zahlt keine doppelte Belohnung'

        # XP-Schwellen wie bisher, aber auch nach dem Speichern nachvollziehbar.
        $levelGame = New-Game (Get-OfflineRoute)
        $levelGame.XP = 45
        $levelGame.Battle = [pscustomobject]@{
            Enemy       = (New-Enemy $levelGame)
            Turn        = 1
            TurnStarted = 1
            BattleLog   = @()
        }
        [void](Update-SaveSchema $levelGame)
        $expectedLevelXP = [int]$levelGame.XP + [int](Get-BattleSettlement $levelGame $true).XP
        Set-TrainHealth $levelGame.Battle.Enemy 0
        Complete-Battle $levelGame
        Assert-True (
            ($levelGame.XP -eq $expectedLevelXP) -and ($levelGame.Level -ge 2)
        ) 'Aufstieg: 50-XP-Schwelle wird erreicht und Stufe erhöht'

        # Ein pausierter Kampf besteht aus Gegner, Rundenzahl und ggf. Reise.
        # Das Kopieren/Laden darf keine neue Gegnerformation erzeugen.
        $pausedGame = New-Game (New-OfflineJourneyRoute)
        $pausedGame.Battle = [pscustomobject]@{
            Enemy       = (New-Enemy $pausedGame)
            Turn        = 5
            TurnStarted = 5
            BattleLog   = @()
            Journey     = (New-BattleJourney $pausedGame.Route)
        }
        $pausedGame.Battle.Journey.TurnsToNextStop = 2
        Save-Game $pausedGame
        $resumedGame = Load-Game
        Assert-True (
            ($null -ne $resumedGame.Battle) -and
            ($resumedGame.Battle.Turn -eq 5) -and
            ($resumedGame.Battle.Journey.TurnsToNextStop -eq 2) -and
            ($resumedGame.Battle.Enemy.Name -eq $pausedGame.Battle.Enemy.Name)
        ) 'Pausieren: Gegner, Runde und Halte-Countdown bleiben gespeichert'
    }
    finally {
        Set-SaveFile $previousSavePath
        if (Test-Path -LiteralPath $testDirectory) {
            Remove-Item -LiteralPath $testDirectory -Recurse -Force
        }
    }
}
