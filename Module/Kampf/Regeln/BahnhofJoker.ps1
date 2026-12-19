#requires -Version 7.6
<#
BahnhofJoker.ps1 - Bahnhof-Joker
Prueft Stationsbedingungen und behandelt Reparatur / Nachfuellen.

Diese Implementierungsdatei wird von Regeln.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Can-Use-Station: Prüft Joker-Freischaltung, Bahnhof in Stage und nicht-aufeinanderfolgende Aktionen.
function Can-Use-Station($Game) {
    if (-not $Game.StationUnlocked) {
        return 'Bahnhof-Joker noch nicht freigeschaltet.'
    }
    # Neue Fahrten haben ein zeitlich begrenztes Haltefenster.
    # Alte Saves ohne Journey benutzen weiterhin die alten Stage-Flags.
    if ($null -ne $Game.Battle -and $null -ne $Game.Battle.Journey) {
        if ([int]$Game.Battle.Journey.StationWindowTurn -ne [int]$Game.Battle.Turn) {
            return 'Noch kein Bahnhof erreicht. Nächsten Halt abwarten.'
        }
    }
    elseif (-not $Game.Route.Stages[$Game.StageIndex].Station) {
        return 'Keine Station in diesem Streckenabschnitt.'
    }
    if ([int]$Game.Battle.Turn -le ([int]$Game.Player.LastStationTurn + 1)) {
        return 'Bahnhof-Joker darf nicht in aufeinanderfolgenden eigenen Zügen genutzt werden.'
    }
    return ''
}


# Invoke-StationAction: Fuehrt eine Bahnhofaktion aus und meldet ausdruecklich,
# ob sie erfolgreich war und einen Spielzug verbraucht.
# Der bisherige Bahnhof-Text bleibt identisch, steuert aber nicht mehr die Regeln.
function Invoke-StationAction($Game, [string]$Action, [int]$WagonIndex = -1) {
    $outcome = [pscustomobject]@{
        Success      = $false
        ConsumesTurn = $false
        Message      = ''
    }

    $reason = Can-Use-Station $Game
    if ($reason) {
        $outcome.Message = $reason
        return $outcome
    }

    $player = $Game.Player
    $message = ''
    switch ($Action) {
        'P' {
            $amount = Add-Passengers $player 12 $true
            $message = ('Bahnhof: +' + $amount + ' Passagiere (maximal 125% je Wagen).')
        }
        'E' {
            $player.Energy = [int]$player.MaxEnergy
            $message = 'Bahnhof: Energie vollständig aufgefüllt.'
        }
        'R' {
            if ($WagonIndex -lt 0 -or
                $WagonIndex -ge @($player.Wagons).Count -or
                -not $player.Wagons[$WagonIndex].Derailed) {
                $outcome.Message = 'Ungültiger/aktiver Wagen.'
                return $outcome
            }

            $wagon = $player.Wagons[$WagonIndex]
            $wagon.RepairProgress = [int]$wagon.RepairProgress + 1

            if ($wagon.RepairProgress -ge $wagon.RepairNeeded) {
                $wagon.Derailed = $false
                $wagon.RepairProgress = 0

                # Nach zwei nicht aufeinanderfolgenden Bahnhofaktionen kommt
                # der Wagen mit einem Teil seiner eigenen HP zurueck.
                $maximum = Get-WagonMaximumHP $wagon
                $wagon.HP = [Math]::Max(1, [int][Math]::Ceiling($maximum / 2.0))
                [void](Sync-TrainHealth $player)
                $message = 'Bahnhof: Wagen wieder angehängt! Alle Effekte sind zurück.'
            }
            else {
                $message = ('Bahnhof: Wiederanhängen ' + $wagon.RepairProgress + '/' + $wagon.RepairNeeded + '. Noch keine Waggoneffekte.')
            }
        }
        default {
            $outcome.Message = 'Unbekannte Bahnhofaktion.'
            return $outcome
        }
    }

    $player.LastStationTurn = [int]$Game.Battle.Turn
    if ($null -ne $Game.Battle.Performance) {
        $Game.Battle.Performance.StationActionsUsed = [int]$Game.Battle.Performance.StationActionsUsed + 1
    }
    $outcome.Success = $true
    $outcome.ConsumesTurn = $true
    $outcome.Message = $message
    return $outcome
}


# Use-Station: Abwaertskompatible Text-Schnittstelle fuer bestehende Aufrufer.
function Use-Station($Game, [string]$Action, [int]$WagonIndex = -1) {
    $outcome = Invoke-StationAction $Game $Action $WagonIndex
    return [string]$outcome.Message
}
