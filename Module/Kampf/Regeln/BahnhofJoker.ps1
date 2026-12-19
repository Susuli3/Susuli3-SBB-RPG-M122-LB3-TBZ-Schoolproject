#requires -Version 5.1
<#
BahnhofJoker.ps1 - Berechnungen und Zustandsänderungen. Keine interaktive Menüschleife.
Diese Datei wird nur von Regeln.psm1 geladen. Nicht direkt starten.
#>

# Can-Use-Station: Prüft Joker-Freischaltung, Bahnhof in Stage und nicht-aufeinanderfolgende Aktionen.
function Can-Use-Station($Game) {
    if (-not $Game.StationUnlocked) { return 'Station-Joker noch nicht freigeschaltet.' }
    if (-not $Game.Route.Stages[$Game.StageIndex].Station) { return 'Keine Station in diesem Streckenabschnitt.' }
    if ([int]$Game.Battle.Turn -le ([int]$Game.Player.LastStationTurn + 1)) { return 'Station-Joker darf nicht in aufeinanderfolgenden eigenen Zügen genutzt werden.' }
    return ''
}


# Use-Station: Bahnhofsaktion: Passagiere, Energie oder mehrstufiges Wiederanhängen.
function Use-Station($Game, [string]$Action, [int]$WagonIndex = -1) {
    $why = Can-Use-Station $Game
    if ($why) { return $why }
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
            if ($WagonIndex -lt 0 -or $WagonIndex -ge @($player.Wagons).Count -or -not $player.Wagons[$WagonIndex].Derailed) { return 'Ungültiger/aktiver Wagen.' }
            $w = $player.Wagons[$WagonIndex]
            # Reparaturfortschritt bleibt zwischen erlaubten Joker-Aktionen erhalten.
            $w.RepairProgress = [int]$w.RepairProgress + 1
            if ($w.RepairProgress -ge $w.RepairNeeded) {
                $w.Derailed = $false
                $w.RepairProgress = 0
                # Beim Entgleisen fällt dieser HP-Beitrag weg.
                # Beim Wiederanhängen kommt er zurück, alter Kampfschaden bleibt relevant.
                $hpPerPassenger = if ($w.Kind -eq 'Second') { 2.0 } elseif ($w.Kind -eq 'First') { 1.3 } else { 0.0 }
                $player.HP = [int]$player.HP + [int][Math]::Ceiling($w.Passengers * $hpPerPassenger)
                Clamp-HP $player
                $message = 'Bahnhof: Wagen wieder angehängt! Alle Effekte sind zurück.'
            }
            else { $message = ('Bahnhof: Wiederanhängen ' + $w.RepairProgress + '/' + $w.RepairNeeded + '. Noch keine Waggoneffekte.') }
        }
        default { return 'Unbekannte Bahnhofaktion.' }
    }
    $player.LastStationTurn = [int]$Game.Battle.Turn
    return $message
}

