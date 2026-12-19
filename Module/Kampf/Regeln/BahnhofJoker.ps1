#requires -Version 5.1
<#
BahnhofJoker.ps1 - Bahnhof-Joker
Prueft Stationsbedingungen und behandelt Reparatur / Nachfuellen.

Diese Implementierungsdatei wird von Regeln.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Can-Use-Station: Prüft Joker-Freischaltung, Bahnhof in Stage und nicht-aufeinanderfolgende Aktionen.
function Can-Use-Station($Game) {
    if (-not $Game.StationUnlocked) {
        return 'Station-Joker noch nicht freigeschaltet.'
    }
    if (-not $Game.Route.Stages[$Game.StageIndex].Station) {
        return 'Keine Station in diesem Streckenabschnitt.'
    }
    if ([int]$Game.Battle.Turn -le ([int]$Game.Player.LastStationTurn + 1)) {
        return 'Station-Joker darf nicht in aufeinanderfolgenden eigenen Zügen genutzt werden.'
    }
    return ''
}


# Use-Station: Bahnhofsaktion: Passagiere, Energie oder mehrstufiges Wiederanhängen.
function Use-Station($Game, [string]$Action, [int]$WagonIndex = -1) {
    $reason = Can-Use-Station $Game
    if ($reason) { return $reason }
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
            if ($WagonIndex -lt 0 -or $WagonIndex -ge @($player.Wagons).Count -or -not $player.Wagons[$WagonIndex].Derailed) {
                return 'Ungültiger/aktiver Wagen.'
            }
            $wagon = $player.Wagons[$WagonIndex]
            # Reparaturfortschritt bleibt zwischen erlaubten Joker-Aktionen erhalten.
            $wagon.RepairProgress = [int]$wagon.RepairProgress + 1
            if ($wagon.RepairProgress -ge $wagon.RepairNeeded) {
                $wagon.Derailed = $false
                $wagon.RepairProgress = 0
                # Beim Entgleisen fällt dieser HP-Beitrag weg.
                # Beim Wiederanhängen kommt er zurück, alter Kampfschaden bleibt relevant.
                $hpPerPassenger = if ($wagon.Kind -eq 'Second') {
                    2.0
                } elseif ($wagon.Kind -eq 'First') {
                    1.3
                } else {
                    0.0
                }
                $player.HP = [int]$player.HP + [int][Math]::Ceiling($wagon.Passengers * $hpPerPassenger)
                Clamp-HP $player
                $message = 'Bahnhof: Wagen wieder angehängt! Alle Effekte sind zurück.'
            }
            else {
                $message = ('Bahnhof: Wiederanhängen ' + $wagon.RepairProgress + '/' + $wagon.RepairNeeded + '. Noch keine Waggoneffekte.')
            }
        }
        default { return 'Unbekannte Bahnhofaktion.' }
    }
    $player.LastStationTurn = [int]$Game.Battle.Turn
    return $message
}
