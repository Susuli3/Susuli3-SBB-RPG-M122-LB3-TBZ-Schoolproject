#requires -Version 7.6
<#
KampfstartUndEnde.ps1 - Kampfbeginn und Kampfende
Vergibt Belohnungen/Strafen und setzt den nachfolgenden Spielzustand.

Diese Implementierungsdatei wird von Regeln.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Start-Battle: Erstellt den Gegner, setzt turnbezogene Werte zurück und autospeichert den Kampf.
function Start-Battle($Game) {
    [void](Update-SaveSchema $Game)
    $isBoss = [bool]$Game.NextBattleBoss
    $enemy = New-Enemy $Game
    if ($isBoss) {
        $enemy.Name = 'Sonderzug - Boss'
        Attach-Wagon $enemy (New-Wagon 'First')
        if ($Game.Region -eq 'Ostschweiz') { Attach-Wagon $enemy (New-Wagon 'Second') }
        [void](Sync-TrainHealth $enemy)
    }
    $Game.NextBattleBoss = $false
    $Game.Player.InspectorUsedSegment = -1
    $enemy.InspectorUsedSegment = -1
    $Game.Player.LastStationTurn = -99
    $Game.Player | Add-Member -NotePropertyName HealingCooldown -NotePropertyValue 0 -Force
    $Game.Player.Guard = $false
    $Game.Player | Add-Member -NotePropertyName PreparedAttack -NotePropertyValue $false -Force
    $Game.Battle = [pscustomobject]@{
        Enemy = $enemy
        Turn = 1
        TurnStarted = 0
        Phase = 'RoundStart'
        BattleLog = @()
        Journey = (New-BattleJourney $Game.Route)
        Performance = (New-PerformanceRecord $Game $enemy $isBoss)
    }
    # Klassische Offline-Etappen ohne Halte-Countdown behalten ihre
    # einmalige Joker-Gelegenheit (sofern schon freigeschaltet).
    if ($Game.StationUnlocked -and $null -eq $Game.Battle.Journey -and
        $Game.Route.Stages[$Game.StageIndex].Station) {
        $Game.Battle.Performance.StationOpportunities = 1
    }
    # Gegner-Meldungen gelten nur für den aktuellen Kampf.
    $Game.EnemyEventLog = @()
    Add-GameLog $Game ((Get-GameText 'KampfstartUndEnde.NeuerKampf') + $enemy.Name + (Get-GameText 'KampfstartUndEnde.Gestartet'))
    Save-Game $Game
}


# Complete-Battle: Vergibt die bisherigen Belohnungen bzw. Strafen EINMAL.
# Auch nach einem Neustart darf ein abgeschlossener Kampf nicht erneut
# Geld oder XP vergeben. Das Ergebnis steht zusätzlich im Ereignisprotokoll.
function Complete-Battle {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [ValidateNotNull()] [pscustomobject] $Game,
        [switch] $Quiet,
        [switch] $PassThru
    )
    if ($null -eq $Game.Battle) { return }
    [void](Update-SaveSchema $Game)
    $player = $Game.Player
    $enemy = $Game.Battle.Enemy
    $victory = ([int]$enemy.HP -le 0)
    $presentationMessages = @()
    $performance = $Game.Battle.Performance
    $settlement = Get-BattleSettlement $Game $victory
    $Game.LastBattleSettlement = $settlement
    Apply-BattleSettlement $Game $settlement

    if ($victory) {
        $Game.ReturnToDepot = $false
        $Game.Wins = [int]$Game.Wins + 1
        $message = ((Get-GameText 'KampfstartUndEnde.Sieg0Chf1XpLeistungsfaktor2') -f
            $settlement.Money, $settlement.XP, $settlement.MultiplierPercent)
        $presentationMessages += $message
        Add-GameLog $Game $message
        Add-GameLog $Game ((Get-GameText 'KampfstartUndEnde.Leistungsbewertung') -f
            $settlement.LevelModifierPercent, $settlement.StrengthModifierPercent,
            $settlement.HealthModifierPercent, $settlement.AbilityModifierPercent,
            $settlement.StationModifierPercent)
        while ([int]$Game.XP -ge ([int]$Game.Level * 50)) {
            $Game.Level = [int]$Game.Level + 1
            $levelMessage = (Get-GameText 'KampfstartUndEnde.StufenaufstiegStufe') + $Game.Level
            $presentationMessages += $levelMessage
            Add-GameLog $Game $levelMessage
        }
        if ($performance.IsBoss) {
            $region = [string]$Game.Region
            if ($region -notin @($Game.Economy.DefeatedBossRegions)) {
                $Game.Economy.DefeatedBossRegions = @($Game.Economy.DefeatedBossRegions) + @($region)
                $Game.Reputation = [Math]::Min(100, [int]$Game.Reputation + 8)
                $Game.Economy.CoolingSingle = [int]$Game.Economy.CoolingSingle + 1
                Add-GameLog $Game ((Get-GameText 'KampfstartUndEnde.BossBesiegt') + $region +
                    (Get-GameText 'KampfstartUndEnde.BossBelohnung'))
            }
        }
        $loot = Roll-MarketLoot $Game
        if ($loot) { Add-GameLog $Game ((Get-GameText 'KampfstartUndEnde.Marktbeute') + $loot) }
        Restore-Wagons $player
        $journey = $Game.Battle.Journey
        # Ein Sieg überspringt die Phase RoundEnd. Auch der letzte ausgeführte
        # Spielerzug zählt für die Fahrt, sonst kämen kurze Kämpfe nie voran.
        if ($journey -and -not $journey.Finished -and $Game.Battle.TurnStarted -eq $Game.Battle.Turn) {
            $arrival = Update-JourneyTurn $Game
            if ($arrival) { $presentationMessages += $arrival }
        }
        if ($null -ne $journey -and -not $journey.Finished) {
            # Abrechnung je Begegnung. Der nächste Gegner übernimmt die Reststrecke.
            $Game.Route | Add-Member -NotePropertyName JourneyProgress -NotePropertyValue $journey.PSObject.Copy() -Force
            # Ein offenes Haltefenster wird im nächsten Kampf zu Runde eins.
            $Game.Route.JourneyProgress.StationWindowTurn = [int]($journey.TurnsToNextStop -le 0)
            $Game.StageIndex = 0
            $Game.InRun = $true
            $Game.Ending = 'SIEG: Fahrt geht weiter.'
            $presentationMessages += ('Kampf gewonnen · Fahrt geht weiter ab ' + $Game.Route.JourneyStops[$journey.CurrentStopIndex].Name)
            Add-GameLog $Game $Game.Ending
        }
        else {
            $Game.Route | Add-Member -NotePropertyName JourneyProgress -NotePropertyValue $null -Force
            $Game.StageIndex = [int]$Game.StageIndex + 1
            if ($Game.StageIndex -ge @($Game.Route.Stages).Count) {
                Complete-CareerJourney $Game
                if ($Game.RouteCompleted) {
                    $letter = Complete-JourneyLetter $Game
                    if ($letter) {
                        $presentationMessages += $letter
                        Add-GameLog $Game $letter
                    }
                }
                $Game.Ending = 'SIEG: Strecke abgeschlossen!'
                if ($Game.CurrentStation) { $presentationMessages += ('Ankunft · ' + $Game.CurrentStation) }
                $Game.InRun = $false
                $Game.StageIndex = 0
                $presentationMessages += $Game.Ending
                Add-GameLog $Game $Game.Ending
            }
        }
    }
    else {
        $Game.Losses = [int]$Game.Losses + 1
        $Game.InRun = $false
        $Game.StageIndex = 0
        $Game.Ending = 'NIEDERLAGE'
        Restore-Wagons $player
        Set-TrainHealth $player 0
        $Game.ReturnToDepot = $true
        $message = ((Get-GameText 'KampfstartUndEnde.NiederlageZuruckZumDepot0Chf') -f $settlement.Money)
        $presentationMessages += $message
        Add-GameLog $Game $message
        Add-GameLog $Game (Get-GameText 'KampfstartUndEnde.ZugFahrunfaehig')
    }

    $contractMessage = Update-SupplierContract $Game $victory $performance
    if ($contractMessage) { Add-GameLog $Game $contractMessage }
    Complete-BattleMarketCycle $Game
    # Nur hier wird ein Kampf endgültig entfernt. Save/Reload kann ihn deshalb
    # weder nochmals abrechnen noch die seltene Beute erneut würfeln.
    $Game.Battle = $null
    Save-Game $Game
    # Die Abrechnung steht bereits im Save, bevor die Konsole sie anzeigt.
    if (-not $Quiet) {
        foreach ($presentationMessage in $presentationMessages) { Write-GameMessage $presentationMessage }
    }
    if ($PassThru) {
        return [pscustomobject]@{ Victory = $victory; Settlement = $settlement; Messages = $presentationMessages }
    }
}
