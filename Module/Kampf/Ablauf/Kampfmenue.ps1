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
    Show-Section (Get-GameText 'Kampfmenue.Kampfergebnis')
    End-Battle $Game

    $moneyDifference = [int]$Game.Player.Money - $moneyBefore
    $xpDifference = [int]$Game.XP - $xpBefore
    Say ''
    Show-Subsection (Get-GameText 'Kampfmenue.Fortschritt')
    $moneyDifferenceText = if ($moneyDifference -gt 0) {
        '+' + $moneyDifference
    }
    else {
        [string]$moneyDifference
    }
    Show-InlineFields -Fields @(
        ((Get-GameText 'Kampfmenue.Geld0Chf') -f $moneyDifferenceText)
        ((Get-GameText 'Kampfmenue.GuthabenChf0') -f $Game.Player.Money)
    )
    Show-InlineFields -Fields @(
        ((Get-GameText 'Kampfmenue.Xp0Gesamt1') -f $xpDifference, $Game.XP)
        ((Get-GameText 'Kampfmenue.Stufe0') -f $Game.Level)
    )
    if ([int]$Game.Level -gt $levelBefore) {
        Say ((Get-GameText 'Kampfmenue.NeueStufeErreicht0') -f $Game.Level)
    }
    if ($null -ne $Game.LastBattleSettlement) {
        $evaluation = $Game.LastBattleSettlement
        Show-Subsection (Get-GameText 'Kampfmenue.Leistungsbewertung')
        Show-InlineFields -Fields @(
            ((Get-GameText 'Kampfmenue.Gegnerstufe0') -f $evaluation.LevelModifierPercent)
            ((Get-GameText 'Kampfmenue.Gegnerstarke0') -f $evaluation.StrengthModifierPercent)
        )
        Show-InlineFields -Fields @(
            ((Get-GameText 'Kampfmenue.Restgesundheit0') -f $evaluation.HealthModifierPercent)
            ((Get-GameText 'Kampfmenue.Fahigkeiten0') -f $evaluation.AbilityModifierPercent)
            ((Get-GameText 'Kampfmenue.HalteEffizienz0') -f $evaluation.StationModifierPercent)
        )
        Say ((Get-GameText 'Kampfmenue.Gesamtfaktor0') -f $evaluation.MultiplierPercent)
    }
    Say ''
    Pause-Info (Get-GameText 'Kampfmenue.ZumDepotEnter')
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
        Show-Section ((Get-GameText 'Kampfmenue.KampfRunde') + $Game.Battle.Turn)
        Show-Stage $Game
        # Effektive Angriffskraft anzeigen, nicht den unskalierten Rohwert.
        $enemyAttackPercentage = Get-RegionalEnemyAttackPercentage $Game
        Show-BattleSummary $Game $enemyAttackPercentage
        Show-BattleLogs $Game  # Getrennte und kompakte Spieler-/Gegner-Meldungen
        $inspectorMenuText = if (-not $player.Inspector) {
            (Get-GameText 'Kampfmenue.BilletkontrolleurNichtVorhanden')
        }
        elseif (Can-Inspect $Game $player) {
            (Get-GameText 'Kampfmenue.BilletkontrolleurBereitsEingesetztOderAmBahnhof')
        }
        else {
            (Get-GameText 'Kampfmenue.BilletkontrolleurBereit')
        }

        $stationMenuText = if (-not $Game.StationUnlocked) {
            (Get-GameText 'Kampfmenue.BahnhofJokerGesperrt')
        }
        elseif (Can-Use-Station $Game) {
            (Get-GameText 'Kampfmenue.BahnhofJokerNochNichtBereit')
        }
        else {
            (Get-GameText 'Kampfmenue.BahnhofJokerBereit')
        }

        if ($Game.Wins -eq 0 -and $Game.Battle.Turn -eq 1) {
            Say (Get-GameText 'Kampfmenue.TippMit1AngreifenHOffnetDas')
        }
        Show-Subsection (Get-GameText 'Kampfmenue.DeinZugGrundaktionen')
        Show-MenuOption '1' (Get-GameText 'Kampfmenue.AngreifenKeineEnergie')
        Show-MenuOption '6' (Get-GameText 'Kampfmenue.VerteidigenNachsterTrefferHalbiert')
        Show-MenuOption '4' ((Get-GameText 'Kampfmenue.Essen20HpVorhanden0') -f $player.Food)
        Say ''
        Show-MenuOption 'A' (Get-GameText 'Kampfmenue.WeitereAktionenWagenfahigkeitenKontrolleBahnhof')
        Show-MenuOption '8' (Get-GameText 'Kampfmenue.ZugUndGegnerImDetailAnsehen')
        Show-MenuOption '9' (Get-GameText 'Kampfmenue.KampfSpeichernUndVerlassen')
        Show-MenuOption 'H' (Get-GameText 'Kampfmenue.SpielhandbuchKampfOhneZugverbrauch')
        Show-MenuOption '0' (Get-GameText 'Kampfmenue.RuckzugKampfAufgeben')
        Say ''
        $choice = Read-Choice (Get-GameText 'Kampfmenue.Aktion')
        if ($choice -eq 'H') {
            Show-GameHelp 'Kampf'
            continue
        }
        if ($choice -eq 'A') {
            do {
                Clear-ScreenSafe
                Show-Section (Get-GameText 'Kampfmenue.Spezialaktionen')
                Say (Get-GameText 'Kampfmenue.GultigeAktionenVerbrauchenEinenZugDerVersuch')
                Show-MenuOption '2' (Get-GameText 'Kampfmenue.GegnerischenWagenEntgleisen2Energie')
                Show-MenuOption '3' $inspectorMenuText
                Show-MenuOption '5' $stationMenuText
                Show-MenuOption '7' (Get-GameText 'Kampfmenue.WagenfahigkeitenKlassenchaosVipSponsoring')
                Show-MenuOption 'H' (Get-GameText 'Hauptmenue.Spielhandbuch')
                Show-MenuOption '0' (Get-GameText 'Kampfmenue.ZuruckZumKampf')
                $choice = Read-Choice (Get-GameText 'Kampfmenue.Spezialaktion')
                if ($choice -eq 'H') { Show-GameHelp 'Spezialaktionen' }
            } while ($choice -eq 'H')
            if ($choice -eq '0') { continue }
            if ($choice -notin @('2','3','5','7')) {
                Say (Get-GameText 'Kampfmenue.UngultigeSpezialaktion')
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
                $target = Read-Choice (Get-GameText 'Kampfmenue.GegnerWagennummer')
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
                        Say (Get-GameText 'Kampfmenue.NichtGenugEnergieOderUngultigerEntgleisterWagen')
                        Pause-Info
                    }
                }
                else {
                    Say (Get-GameText 'Kampfmenue.BitteEineGultigeGegnerWagennummerEingeben')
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
                    Say (Get-GameText 'Kampfmenue.KontrolleurNichtBereit')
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
                    Say (Get-GameText 'Kampfmenue.KeinEssenVorhanden')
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
                    do {
                        Clear-ScreenSafe
                        Show-Section (Get-GameText 'Kampfmenue.BahnhofJoker')
                        Show-Stage $Game
                        Show-MenuOption 'P' (Get-GameText 'Kampfmenue.PassagiereAufnehmen12Bis125ProWagen')
                        Show-MenuOption 'E' (Get-GameText 'Kampfmenue.EnergieVollstandigAuffullen')
                        Show-MenuOption 'R' (Get-GameText 'Kampfmenue.EntgleistenWagenSchrittweiseWiederAnhangen')
                        Show-MenuOption 'H' (Get-GameText 'Hauptmenue.Spielhandbuch')
                        Say ''
                        $option = Read-Choice (Get-GameText 'Kampfmenue.Bahnhofaktion')
                        if ($option -eq 'H') { Show-GameHelp 'Bahnhof' }
                    } while ($option -eq 'H')
                    $index = -1
                    if ($option -eq 'R') {
                        Show-Train $player
                        $answer = Read-Choice (Get-GameText 'Kampfmenue.EigeneWagennummer')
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
                do {
                    Clear-ScreenSafe
                    Show-Section (Get-GameText 'Kampfmenue.Wagenfahigkeiten')
                    Say (Get-GameText 'Kampfmenue.DieseFahigkeitenKommenVonDenMontiertenWagen')
                    Say (Get-GameText 'Kampfmenue.SieBrauchenKeineGekauftenPersonenItems')
                    Show-MenuOption 'S' (Get-GameText 'Kampfmenue.Klassenchaos15UngultigeBilletteGegnerische1Klasse')
                    Show-MenuOption 'V' (Get-GameText 'Kampfmenue.VipSponsoring20UmklassierungEigene2Klasse')
                    Show-MenuOption 'H' (Get-GameText 'Hauptmenue.Spielhandbuch')
                    Say ''
                    $type = Read-Choice (Get-GameText 'Kampfmenue.Fahigkeit')
                    if ($type -eq 'H') { Show-GameHelp 'Spezialaktionen' }
                } while ($type -eq 'H')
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
                Show-Section (Get-GameText 'Kampfmenue.Details')
                Show-Subsection (Get-GameText 'Kampfmenue.DeinZug')
                Show-Train $player
                Show-Subsection (Get-GameText 'Kampfmenue.Gegner')
                Show-Train $enemy
                Pause-Info
            }
            '9' {
                # Ein Spielzug wird NICHT verbraucht. Sämtliche Kampfwerte,
                # Gegner, Halte und Countdown stehen bereits im Saveobjekt.
                Add-GameLog $Game (Get-GameText 'Kampfmenue.KampfPausiertUndSpielstandGespeichert')
                Save-Game $Game
                Say (Get-GameText 'Kampfmenue.SpielstandGespeichertDerselbeKampfWirdBeimLaden')
                Pause-Info (Get-GameText 'Kampfmenue.ZumHauptmenuEnter')
                return 'Q'
            }
            '0' {
                $message = Action-Retreat $Game
                Say $message
                Add-GameLog $Game $message
                Save-Game $Game
                Pause-Info (Get-GameText 'Kampfmenue.ZumDepotEnter')
            }
            default {
                Say (Get-GameText 'Kampfmenue.UngultigeEingabeKeinZugVerbraucht')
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
        Show-Subsection (Get-GameText 'Kampfmenue.Gegnerzug')
        Show-ConsolePulse (Get-GameText 'Kampfmenue.Gegnerzug2')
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
