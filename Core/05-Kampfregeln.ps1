#requires -Version 5.1
<#
KAMPFMECHANIKEN UND KAMPFENDE
Funktionen verändern den Zustand von Spieler, Gegner und Wagen.
Keine Read-Host-Menüs hier: Diese gehören zu 06-Kampfablauf.ps1.
Nach einer Niederlage wird der Zug ins Depot geleitet; erst der Depot-Service stellt ihn wieder her.
#>

# Deal-Damage: Rechnet Schaden, Schutz und Überfüllungs-Effekte ein; ändert NUR HP, nicht Angriff.
function Deal-Damage($Victim, [int]$Amount, [int]$StagePenalty = 0) {
    $amount = [Math]::Max(0, $Amount - $StagePenalty)
    if ($Victim.Guard) { $amount = [int][Math]::Ceiling($amount / 2.0); $Victim.Guard = $false }
    if ((Get-Stats $Victim).Overcrowded -gt 0) { $amount = [int][Math]::Ceiling($amount * 1.15) }
    $Victim.HP = [Math]::Max(0, [int]$Victim.HP - $amount)
    return $amount
}

# Begin-Battle: Erstellt den Gegner, setzt turnbezogene Werte zurück und autospeichert den Kampf.
function Begin-Battle($Game) {
    $enemy = New-Enemy $Game
    $Game.Player.LastStationTurn = -99
    $Game.Player.Guard = $false
    $Game.Battle = [pscustomobject]@{ Enemy = $enemy; Turn = 1; TurnStarted = 0; BattleLog = @() }
    # Gegner-Meldungen gelten nur für den aktuellen Kampf.
    $Game.EnemyEventLog = @()
    Add-GameLog $Game ('Neuer Kampf gegen ' + $enemy.Name + ' gestartet.')
    Save-Game $Game
}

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

# Inspector-Check: Chance-basierte Billetkontrolle mit kleinen Bussen, Malus oder Fahrgastentfernung.
function Inspector-Check($Source, $Target) {
    if (-not $Source.Inspector) { return 'Kein Kontrolleur im Personal-Slot.' }
    if ($Source.InspectorCooldown -gt 0) { return 'Kontrolleur ist noch im Cooldown.' }
    $Source.InspectorCooldown = 3
    # Ungültige Tickets sind pro Wagen simuliert (keine echten API-Personendaten).
    $invalid = 0
    foreach ($w in @($Target.Wagons)) {
        if (-not $w.Derailed) { $invalid += [int]$w.InvalidTickets }
    }
    if ($invalid -le 0) { return 'Billetkontrolle: Alle Tickets gültig / keine Verstösse.' }
    $passengerCount = [Math]::Max(1, (Get-Stats $Target).Passengers)
    # Grössere Quote ungültiger Tickets = höhere Erfolgswahrscheinlichkeit.
    # Compliance-Upgrade des ZIELS senkt diese Chance.
    $chance = Limit (40 + [int][Math]::Floor(100.0 * $invalid / $passengerCount) - ([int]$Target.InspectorUpgrade * 12)) 10 85
    if ((Random-Number 1 100) -gt $chance) { return 'Billetkontrolle: Keine Verstösse entdeckt.' }
    $roll = Random-Number 1 100
    if ($roll -le 45) {
        $fine = Random-Number 5 12
        $Target.Money = [Math]::Max(0, [int]$Target.Money - $fine)
        $Target.FineTurns = 2
        return ('Billetkontrolle: CHF ' + $fine + ' Busse und 2 Züge -15% Angriff.')
    }
    elseif ($roll -le 85) {
        $n = Eject-Passengers $Target ([Math]::Min($invalid, (Random-Number 3 7)))
        return ('Billetkontrolle: ' + $n + ' Personen hinausgeworfen. HP UND Schaden können sinken.')
    }
    else {
        $n = Eject-Passengers $Target ([Math]::Min($invalid, (Random-Number 2 4)))
        $fine = Random-Number 4 9
        $Target.Money = [Math]::Max(0, [int]$Target.Money - $fine)
        return ('Billetkontrolle: ' + $n + ' Personen entfernt und CHF ' + $fine + ' Busse.')
    }
}

# Action-Attack: Berechnet einen normalen Angriff, einschliesslich Baustellen-/Verspätungs-Debuffs.
function Action-Attack($Attacker, $Victim, $Stage) {
    $power = (Get-Stats $Attacker).Attack
    if ($Stage.Construction) { $power = [Math]::Max(1, [int][Math]::Floor($power * 0.85)) }
    if ([int]$Stage.Delay -ge 3) { $power = [Math]::Max(1, [int][Math]::Floor($power * 0.90)) }
    $damage = [Math]::Max(2, [int][Math]::Floor($power * (Random-Number 65 95) / 100.0))
    $dealt = Deal-Damage $Victim $damage 0
    return ('{0} greift an: {1} HP Schaden.' -f $Attacker.Name,$dealt)
}

# Action-Derail: Spezialaktion: kostet Energie und hat eine feste Erfolgschance auf Entgleisung.
function Action-Derail($Attacker, $Victim, [int]$Index) {
    if ($Attacker.Energy -lt 2) { return 'Nicht genug Energie (2 erforderlich).' }
    if ($Index -lt 0 -or $Index -ge @($Victim.Wagons).Count -or $Victim.Wagons[$Index].Derailed) { return 'Ungültiges Ziel.' }
    $Attacker.Energy = [int]$Attacker.Energy - 2
    $small = Deal-Damage $Victim 4
    # Derzeit entgleisen Wagen durch diese Aktion (60% Chance),
    # NICHT weil ein Wagen eine eigene HP-Leiste verliert.
    if ((Random-Number 1 100) -le 60) {
        [void](Derail-Wagon $Victim $Index)
        return ('Rangiermanöver: ' + (Wagon-Label $Victim.Wagons[$Index]) + ' entgleist! Alle Effekte aus. (+' + $small + ' HP-Schaden)')
    }
    return ('Rangiermanöver gescheitert. Nur ' + $small + ' HP Schaden.')
}

# Turn-Start: Beginn eigener Runde: Restaurant produziert Essen; Cooldowns sinken.
function Turn-Start($Game) {
    $p = $Game.Player
    if (Has-Restaurant $p) {
        $p.Food = [Math]::Min(5, [int]$p.Food + 1)
        Say 'Restaurantwagen produziert +1 Essen.'
    }
    if ($p.InspectorCooldown -gt 0) { $p.InspectorCooldown-- }
    if ($p.FineTurns -gt 0) { $p.FineTurns-- }
}

# Select-EnemyAction: Testbare KI-Entscheidung anhand eines Würfels (1..100).
# 1..12: Kontrolle, 13..24: Entgleisung, 25..30: Essen, 31..100: Angriff.
# Falls eine Spezialaktion nicht möglich ist, wird direkt angegriffen.
# So greift der Gegner mindestens in 70% seiner eigenen Züge an.
function Select-EnemyAction($Game, [int]$Roll) {
    $enemy = $Game.Battle.Enemy
    $player = $Game.Player
    $active = @($player.Wagons | Where-Object { -not $_.Derailed })
    if ($Roll -le 12 -and $enemy.Inspector -and $enemy.InspectorCooldown -eq 0) { return 'Inspect' }
    if ($Roll -ge 13 -and $Roll -le 24 -and $enemy.Energy -ge 2 -and $active.Count -gt 1) { return 'Derail' }
    if ($Roll -ge 25 -and $Roll -le 30 -and $enemy.Food -gt 0 -and $enemy.HP -lt ((Get-Stats $enemy).MaxHP - 12)) { return 'Heal' }
    return 'Attack'
}

# Enemy-Turn: Einfache Gegner-KI wählt zwischen Kontrolle, Entgleisung, Essen und Angriff.
function Enemy-Turn($Game) {
    $e = $Game.Battle.Enemy
    $p = $Game.Player
    if ($e.HP -le 0 -or $p.HP -le 0) { return }
    if ($e.InspectorCooldown -gt 0) { $e.InspectorCooldown-- }
    if ($e.FineTurns -gt 0) { $e.FineTurns-- }
    if (Has-Restaurant $e) { $e.Food = [Math]::Min(5, [int]$e.Food + 1) }
    # 70% Grundwahrscheinlichkeit für einen Angriff; Spezialzüge seltener.
    $aktion = Select-EnemyAction $Game (Random-Number 1 100)
    $meldung = ''
    switch ($aktion) {
        'Inspect' { $meldung = Inspector-Check $e $p }
        'Derail' {
            $candidates = @()
            for ($i=0; $i -lt @($p.Wagons).Count; $i++) { if (-not $p.Wagons[$i].Derailed) { $candidates += $i } }
            $target = $candidates | Get-Random
            $meldung = Action-Derail $e $p $target
        }
        'Heal' {
            $e.Food--
            $e.HP = Limit ([int]$e.HP + 15) 0 (Get-Stats $e).MaxHP
            $meldung = 'Restaurant: +15 HP.'
        }
        default { $meldung = Action-Attack $e $p $Game.Route.Stages[$Game.StageIndex] }
    }
    # Separater Verlauf für Gegnerzüge; wird im Save mitgespeichert.
    $logEintrag = '[Gegner] ' + $meldung
    Say $logEintrag
    Add-EnemyLog $Game $logEintrag
}

# End-Battle: Gibt Belohnung oder Niederlagenstrafe, repariert temporäre Entgleisungen und speichert.
function End-Battle($Game) {
    $p = $Game.Player
    $e = $Game.Battle.Enemy
    if ($e.HP -le 0) {
        $Game.ReturnToDepot = $false
        Say 'SIEG! +35 CHF / +25 XP.'
        $p.Money = [int]$p.Money + 35
        $Game.XP = [int]$Game.XP + 25
        $Game.Wins = [int]$Game.Wins + 1
        if ($Game.XP -ge $Game.Level * 50) { $Game.Level++; Say ('LEVEL UP! Level ' + $Game.Level) }
        Restore-Wagons $p
        $Game.StageIndex++
        if ($Game.StageIndex -ge @($Game.Route.Stages).Count) {
            $Game.Ending = 'SIEG: Strecke abgeschlossen!'
            $Game.InRun = $false
            $Game.StageIndex = 0
            Say $Game.Ending
        }
    }
    else {
        Say 'NIEDERLAGE! Zurück zum Depot, -10 CHF.'
        $p.Money = [Math]::Max(0, [int]$p.Money - 10)
        $Game.Losses++
        $Game.InRun = $false
        $Game.StageIndex = 0
        $Game.Ending = 'NIEDERLAGE'
        # Entgleisungen sind nur für den Kampf gültig: Wagen sind im Depot
        # wieder angebracht. Fahrgäste kommen dadurch NICHT zurück.
        Restore-Wagons $p
        # Die HP bleiben nach einer Niederlage bei 0. Der Spieler entscheidet
        # im Depot selbst, wann er die kostenlose Wiederherstellung verwendet.
        # Wichtig: Ohne Passagiere ist MaxHP/ATK weiter nur 1 (kein Bug).
        $p.HP = 0
        # Der Launcher öffnet nach dem Kampf automatisch das Depot.
        # Das Flag wird gespeichert, damit es einen Neustart übersteht.
        $Game.ReturnToDepot = $true
        Add-GameLog $Game 'Niederlage: Zug fahrunfähig. Im Depot mit [8] instandsetzen.'
    }
    $Game.Battle = $null
    Save-Game $Game
}
