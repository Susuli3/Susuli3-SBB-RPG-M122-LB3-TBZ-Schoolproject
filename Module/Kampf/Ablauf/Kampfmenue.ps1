#requires -Version 7.6
<#
Kampfmenue.ps1 - Interaktiver Kampfablauf
Steuert Aktionen, Eingabepruefung und den Wechsel der Kampfphasen.

Diese Implementierungsdatei wird von Ablauf.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Complete-BattleWithSummary: Eine sichtbare Ergebnisansicht verhindert,
# dass Siegesmeldungen beim automatischen Depot-Wechsel verschwinden.
# End-Battle bleibt die einzige Funktion, die Belohnungen/Strafen vergibt.
function Complete-BattleWithSummary($Game) {
    $moneyBefore = [int]$Game.Player.Money
    $xpBefore = [int]$Game.XP
    $levelBefore = [int]$Game.Level

    Clear-ScreenSafe
    Show-Section 'KAMPFERGEBNIS'
    End-Battle $Game

    $moneyDifference = [int]$Game.Player.Money - $moneyBefore
    $xpDifference = [int]$Game.XP - $xpBefore
    Say ''
    Show-Subsection 'FORTSCHRITT'
    $moneyDifferenceText = if ($moneyDifference -gt 0) {
        '+' + $moneyDifference
    }
    else {
        [string]$moneyDifference
    }
    Show-InlineFields -Fields @(
        ('Geld: {0} CHF' -f $moneyDifferenceText)
        ('Guthaben: CHF {0}' -f $Game.Player.Money)
    )
    Show-InlineFields -Fields @(
        ('XP: +{0} (gesamt {1})' -f $xpDifference, $Game.XP)
        ('Stufe: {0}' -f $Game.Level)
    )
    if ([int]$Game.Level -gt $levelBefore) {
        Say ('    Neue Stufe erreicht: {0}' -f $Game.Level)
    }
    if ($null -ne $Game.LastBattleSettlement) {
        $evaluation = $Game.LastBattleSettlement
        Show-Subsection 'LEISTUNGSBEWERTUNG'
        Show-InlineFields -Fields @(
            ('Gegnerstufe: {0}%' -f $evaluation.LevelModifierPercent)
            ('Gegnerstärke: {0}%' -f $evaluation.StrengthModifierPercent)
        )
        Show-InlineFields -Fields @(
            ('Restgesundheit: {0}%' -f $evaluation.HealthModifierPercent)
            ('Fähigkeiten: {0}%' -f $evaluation.AbilityModifierPercent)
            ('Halte-Effizienz: {0}%' -f $evaluation.StationModifierPercent)
        )
        Say ('    Gesamtfaktor: {0}%' -f $evaluation.MultiplierPercent)
    }
    Say ''
    Pause-Info 'Zum Depot: ENTER'
}


# Battle-Loop: Eine Menüwahl verbraucht genau dann einen Spielzug,
# wenn $actionUsed auf $true gesetzt wurde. Falsche Eingaben, Details und
# das Speichern/Verlassen über [9] verändern den Rundenstand nicht.
# TurnStarted verhindert doppelte Ressourceneffekte nach einem Neustart.
function Battle-Loop($Game) {
    while ($null -ne $Game.Battle) {
        $player = $Game.Player
        $enemy = $Game.Battle.Enemy
        $stage = $Game.Route.Stages[$Game.StageIndex]

        # Auch ein zuvor gespeicherter, bereits beendeter Kampf wird sauber
        # abgerechnet. Der Spieler kann nicht versehentlich erneut angreifen.
        if ($enemy.HP -le 0 -or $player.HP -le 0) {
            Complete-BattleWithSummary $Game
            return
        }

        # Zuerst die Ressourcen der neuen Runde aktualisieren.
        # So sind Essen und Abklingzeiten in der Anzeige nicht veraltet.
        if ($Game.Battle.TurnStarted -ne $Game.Battle.Turn) {
            Turn-Start $Game
            $Game.Battle.TurnStarted = $Game.Battle.Turn
            Save-Game $Game
        }

        Clear-ScreenSafe
        Show-Section ('KAMPF - RUNDE ' + $Game.Battle.Turn)
        Show-Stage $Game
        # Effektive Angriffskraft anzeigen, nicht den unskalierten Rohwert.
        $enemyAttackPercentage = Get-RegionalEnemyAttackPercentage $Game
        Show-BattleSummary $Game $enemyAttackPercentage
        Show-BattleLogs $Game  # Getrennte und kompakte Spieler-/Gegner-Meldungen
        $inspectorMenuText = if (-not $player.Inspector) {
            'Billetkontrolleur (nicht vorhanden)'
        }
        elseif (Can-Inspect $Game $player) {
            'Billetkontrolleur (bereits eingesetzt oder am Bahnhof)'
        }
        else {
            'Billetkontrolleur (bereit)'
        }

        $stationMenuText = if (-not $Game.StationUnlocked) {
            'Bahnhof-Joker (gesperrt)'
        }
        elseif (Can-Use-Station $Game) {
            'Bahnhof-Joker (noch nicht bereit)'
        }
        else {
            'Bahnhof-Joker (bereit)'
        }

        if ($Game.Wins -eq 0 -and $Game.Battle.Turn -eq 1) {
            Say '    TIPP FÜR EINSTEIGER: Mit [1] angreifen. [H] erklärt alle Aktionen.'
        }
        Show-Subsection 'DEIN ZUG - GRUNDAKTIONEN'
        Show-MenuOption '1' 'Angreifen (keine Energie)'
        Show-MenuOption '6' 'Verteidigen (nächster Treffer halbiert)'
        Show-MenuOption '4' ('Essen (+20 HP; vorhanden: {0})' -f $player.Food)
        Say ''
        Show-MenuOption 'A' 'Weitere Aktionen (Wagenfähigkeiten, Kontrolle, Bahnhof)'
        Show-MenuOption '8' 'Zug und Gegner im Detail ansehen'
        Show-MenuOption '9' 'Kampf speichern und verlassen'
        Show-MenuOption 'H' 'Kampf erklären (ohne Zugverbrauch)'
        Show-MenuOption '0' 'Rückzug (Kampf aufgeben)'
        Say ''
        $choice = Read-Choice '  Aktion'
        if ($choice -eq 'H') {
            Show-GameHelp 'Kampf'
            continue
        }
        if ($choice -eq 'A') {
            Clear-ScreenSafe
            Show-Section 'SPEZIALAKTIONEN'
            Say '    Gültige Aktionen verbrauchen einen Zug. Der Versuch kann misslingen.'
            Show-MenuOption '2' 'Gegnerischen Wagen entgleisen (2 Energie)'
            Show-MenuOption '3' $inspectorMenuText
            Show-MenuOption '5' $stationMenuText
            Show-MenuOption '7' 'Wagenfähigkeiten: Klassenchaos / VIP-Sponsoring'
            Show-MenuOption '0' 'Zurück zum Kampf'
            $choice = Read-Choice '  Spezialaktion'
            if ($choice -eq '0') { continue }
            if ($choice -notin @('2','3','5','7')) {
                Say 'Ungültige Spezialaktion.'
                Pause-Info
                continue
            }
        }
        $actionUsed = $false
        switch ($choice) {
            '1' {
                $message = Action-Attack $player $enemy $stage
                Say $message
                Add-GameLog $Game $message
                $actionUsed = $true
            }
            '2' {
                $target = Read-Choice 'Gegner-Wagennummer'
                if ($target -match '^\d+$') {
                    $index = [int]$target - 1
                    if ($player.Energy -ge 2 -and
                        $index -ge 0 -and $index -lt @($enemy.Wagons).Count -and
                        -not $enemy.Wagons[$index].Derailed) {
                        $message = Action-Derail $player $enemy $index
                        Say $message
                        Add-GameLog $Game $message
                        $actionUsed = $true
                    }
                    else {
                        Say 'Nicht genug Energie oder ungültiger/entgleister Wagen.'
                        Pause-Info
                    }
                }
                else {
                    Say 'Bitte eine gültige Gegner-Wagennummer eingeben.'
                    Pause-Info
                }
            }
            '3' {
                if (-not (Can-Inspect $Game $player)) {
                    $message = Inspector-Check $player $enemy $Game
                    Say $message
                    Add-GameLog $Game $message
                    $actionUsed = $true
                }
                else {
                    Say 'Kontrolleur nicht bereit.'
                    Pause-Info
                }
            }
            '4' {
                # Zustandsänderung ist in den Regeln; hier nur Wahl und Ausgabe.
                if ($player.Food -gt 0) {
                    $message = Action-Eat $player
                    Say $message
                    Add-GameLog $Game $message
                    $actionUsed = $true
                }
                else {
                    Say 'Kein Essen vorhanden.'
                    Pause-Info
                }
            }
            '5' {
                $reason = Can-Use-Station $Game
                if ($reason) {
                    Say $reason
                    Pause-Info
                }
                else {
                    Clear-ScreenSafe
                    Show-Section 'BAHNHOF-JOKER'
                    Show-Stage $Game
                    Show-MenuOption 'P' 'Passagiere aufnehmen (+12, bis 125% pro Wagen)'
                    Show-MenuOption 'E' 'Energie vollständig auffüllen'
                    Show-MenuOption 'R' 'Entgleisten Wagen schrittweise wieder anhängen'
                    Say ''
                    $option = Read-Choice '  Bahnhofaktion'
                    $index = -1
                    if ($option -eq 'R') {
                        Show-Train $player
                        $answer = Read-Choice 'Eigene Wagennummer'
                        if ($answer -match '^\d+$') { $index = [int]$answer - 1 }
                    }
                    $result = Invoke-StationAction $Game $option $index
                    Say $result.Message
                    if ($result.ConsumesTurn) {
                        Add-GameLog $Game $result.Message
                        $actionUsed = $true
                    }
                    else {
                        Pause-Info
                    }
                }
            }
            '6' {
                $message = Action-Defend $player
                Say $message
                Add-GameLog $Game $message
                $actionUsed = $true
            }
            '7' {
                Clear-ScreenSafe
                Show-Section 'WAGENFÄHIGKEITEN'
                Say '    Diese Fähigkeiten kommen von den montierten Wagen.'
                Say '    Sie brauchen keine gekauften Personen-Items.'
                Show-MenuOption 'S' 'Klassenchaos: 15% ungültige Billette, gegnerische 1. Klasse -30% für 2 Angriffe'
                Show-MenuOption 'V' 'VIP-Sponsoring: 20% Umklassierung, eigene 2. Klasse +30% für 2 Angriffe'
                Say ''
                $type = Read-Choice '  Fähigkeit'
                $result = Invoke-WagonAbility $player $enemy $type
                Say $result.Message
                if ($result.ConsumesTurn) {
                    $Game.Battle.Performance.EffectiveAbilityUses = [int]$Game.Battle.Performance.EffectiveAbilityUses + 1
                    Add-GameLog $Game $result.Message
                    $actionUsed = $true
                }
                else { Pause-Info }
            }
            '8' {
                Clear-ScreenSafe
                Show-Section 'DETAILS'
                Show-Subsection 'DEIN ZUG'
                Show-Train $player
                Show-Subsection 'GEGNER'
                Show-Train $enemy
                Pause-Info
            }
            '9' {
                # Ein Spielzug wird NICHT verbraucht. Sämtliche Kampfwerte,
                # Gegner, Halte und Countdown stehen bereits im Saveobjekt.
                Add-GameLog $Game 'Kampf pausiert und Spielstand gespeichert.'
                Save-Game $Game
                Say 'Spielstand gespeichert. Derselbe Kampf wird beim Laden fortgesetzt.'
                Pause-Info 'Zum Hauptmenü: ENTER'
                return 'Q'
            }
            '0' {
                $message = Action-Retreat $Game
                Say $message
                Add-GameLog $Game $message
                Save-Game $Game
                Pause-Info 'Zum Depot: ENTER'
            }
            default {
                Say 'Ungültige Eingabe; kein Zug verbraucht.'
                Pause-Info
            }
        }
        if ($null -eq $Game.Battle) { break }
        # Ungültige Aktionen kosten keinen Spielzug.
        if (-not $actionUsed) { continue }
        if (@($player.Wagons | Where-Object { $_.Derailed }).Count -gt 0) {
            $Game.Battle.Performance.PlayerDerailOccurred = $true
        }
        Save-Game $Game
        if ($enemy.HP -le 0 -or $player.HP -le 0) {
            Complete-BattleWithSummary $Game
            break
        }
        Say ''
        Show-Subsection 'GEGNERZUG'
        Show-ConsolePulse 'Gegnerzug'
        Enemy-Turn $Game
        if ($enemy.HP -le 0 -or $player.HP -le 0) {
            Complete-BattleWithSummary $Game
            break
        }
        # Ankunft und Haltefenster erst nach beiden Aktionen fortschreiben.
        # Invalides Menueverhalten laesst diesen Countdown unveraendert.
        $arrivalMessage = Advance-JourneyTurn $Game
        if ($arrivalMessage) {
            Say $arrivalMessage
            Add-GameLog $Game $arrivalMessage
        }
        $Game.Battle.Turn++
        Save-Game $Game
    }
}
