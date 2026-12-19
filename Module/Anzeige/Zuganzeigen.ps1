#requires -Version 7.6
<#
Zuganzeigen.ps1 - Zug- und Streckenanzeigen
Formatiert Status, Wagen, Passagiere und Streckeninformationen.

Diese Implementierungsdatei wird von Anzeige.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Wagon-Label: Bestehende Anzeige-Funktion fuer alle Spielansichten.
# Die Bezeichnung kommt aus dem Zug-Modul; dort liegen auch die Wagentypen.
function Wagon-Label($Wagon) {
    return (Get-WagonLabel $Wagon)
}

# Wagon-EffectText: Liefert die Beschreibung eines Wagen-Effekts für das Depot.
function Wagon-EffectText($Wagon) {
    $definition = Get-WagonDefinition ([string]$Wagon.Kind)
    if ($null -eq $definition) {
        return 'Spezialwagen.'
    }

    if ([int]$Wagon.Decks -gt 1 -and $definition.ContainsKey('DoubleDeckDescription')) {
        return [string]$definition.DoubleDeckDescription
    }

    return [string]$definition.EffectDescription
}

# Person-ItemDescription: Erklärt die zwei derzeitigen Verbrauchsgegenstände für Passagiergruppen.
function Person-ItemDescription([string]$Code) {
    $itemDefinition = Get-PassengerItemDefinition $Code
    if ($null -eq $itemDefinition) {
        return 'Unbekannter Personentyp.'
    }
    return [string]$itemDefinition.Description
}


# Show-TrainValuesGrid: Die zwei vertrauten Statuszeilen bleiben erhalten.
# Die Abstaende zwischen Feldern werden je nach Fensterbreite berechnet.
function Show-TrainValuesGrid($Train, $Stats) {
    Show-InlineFields -Fields @(
        ('HP {0}/{1}' -f $Train.HP, $Stats.MaxHP)
        ('Angriff {0}' -f $Stats.Attack)
        ('Passagiere {0}/{1}' -f $Stats.Passengers, $Stats.Capacity)
    )

    Show-InlineFields -Fields @(
        ('Energie {0}/{1}' -f $Train.Energy, $Train.MaxEnergy)
        ('Essen {0}' -f $Train.Food)
        ('Guthaben CHF {0}' -f $Train.Money)
    )
}


# Show-WagonGrid: Alle Wagen verwenden DIESELBEN berechneten Spalten.
# Die Wageninformationen werden erst gesammelt und dann gemeinsam ausgerichtet.
function Show-WagonGrid($Train) {
    $wagons = @($Train.Wagons)

    if ($wagons.Count -eq 0) {
        Say '    Keine Wagen vorhanden.'
        return
    }

    $wagonRows = @()
    $wagonNumber = 1

    foreach ($wagon in $wagons) {
        $wagonStatus = if ($wagon.Derailed) { 'ENTGLEIST' } else { 'aktiv' }
        $repairText = 'Wagen-HP {0}/{1}' -f $wagon.HP, (Get-WagonMaximumHP $wagon)

        if ($wagon.Derailed) {
            $repairText += '   |   Wiederanhängen {0}/{1} Aktionen' -f $wagon.RepairProgress, $wagon.RepairNeeded
        }

        $wagonRows += [pscustomobject]@{
            Number     = $wagonNumber
            Name       = (Wagon-Label $wagon)
            Passengers = ('{0}/{1}' -f $wagon.Passengers, $wagon.Capacity)
            Status     = $wagonStatus
            Repair     = $repairText
        }

        $wagonNumber++
    }

    foreach ($line in @(Format-WagonRows -Rows $wagonRows)) {
        Say $line
    }
}


# Show-BattleSummary: Kampfstatus mit denselben Statusfeldern wie zuvor.
function Show-BattleSummary($Game, [int]$EnemyAttackPercentage = 100) {
    $player = $Game.Player
    $enemy = $Game.Battle.Enemy
    $playerStats = Get-Stats $player
    $enemyStats = Get-Stats $enemy

    Show-Subsection 'KAMPFSTATUS'
    if ($player.VIPBoostAttacks -gt 0) {
        Say ('    VIP-Sponsoring aktiv: noch {0} Angriffe' -f $player.VIPBoostAttacks)
    }
    if ($player.FirstClassDisruptionAttacks -gt 0) {
        Say ('    Klassenchaos wirkt auf deine 1. Klasse: noch {0} Angriffe' -f $player.FirstClassDisruptionAttacks)
    }

    Say ('    DU: {0} [{1}]' -f $player.Name, $player.Category)
    Show-HealthBar 'HP' ([int]$player.HP) ([int]$playerStats.MaxHP)
    Show-InlineFields -Fields @(
        ('Angriff {0}' -f $playerStats.Attack)
        ('Passagiere {0}/{1}' -f $playerStats.Passengers, $playerStats.Capacity)
    )
    Show-InlineFields -Fields @(
        ('Energie {0}/{1}' -f $player.Energy, $player.MaxEnergy)
        ('Essen {0}' -f $player.Food)
    )

    Say ''
    Say ('    GEGNER: {0} [{1}]' -f $enemy.Name, $enemy.Category)
    Show-HealthBar 'HP' ([int]$enemy.HP) ([int]$enemyStats.MaxHP)

    # Der Grundwert kommt aus der Wagenformation. Bei niedriger Spielerstufe
    # greift der Gegner schwaecher an, ohne die Formation selbst zu veraendern.
    $enemyAttackLabel = ('Angriff {0}' -f $enemyStats.Attack)
    if ($EnemyAttackPercentage -lt 100) {
        $effectiveAttack = [Math]::Max(
            1, [int][Math]::Floor($enemyStats.Attack * $EnemyAttackPercentage / 100.0)
        )
        $enemyAttackLabel = ('Angriff {0} ({1}% von {2})' -f
            $effectiveAttack, $EnemyAttackPercentage, $enemyStats.Attack)
    }

    Show-InlineFields -Fields @(
        $enemyAttackLabel
        ('Passagiere {0}/{1}' -f $enemyStats.Passengers, $enemyStats.Capacity)
    )
    Show-InlineFields -Fields @(
        ('Energie {0}/{1}' -f $enemy.Energy, $enemy.MaxEnergy)
        ('Essen {0}' -f $enemy.Food)
    )
}


# Show-DepotTrainSummary: Zugansicht und Depot nutzen dieselben Wagenzeilen.
function Show-DepotTrainSummary($Train) {
    $stats = Get-Stats $Train

    Show-Subsection 'DEIN ZUG'
    Say ('    {0} [{1}]' -f $Train.Name, $Train.Category)
    Show-TrainValuesGrid $Train $stats
    Say ''
    Show-WagonGrid $Train

    if ($stats.Overcrowded -gt 0) {
        Say ('    Überfüllung: +{0} Passagiere; Angriffs-/Abwehrmalus' -f $stats.Overcrowded)
    }
}


# Show-Train: Detaillierte Anzeige verwendet dieselben Status- und Wagenfunktionen.
function Show-Train($Train) {
    $stats = Get-Stats $Train

    Say ('    {0} [{1}]' -f $Train.Name, $Train.Category)
    Show-TrainValuesGrid $Train $stats

    if ($stats.Overcrowded -gt 0) {
        Say ('    ! ÜBERFÜLLT: +{0} Passagiere; Angriffs-/Abwehrmalus' -f $stats.Overcrowded)
    }

    Say ''
    Say '    WAGEN'
    Show-WagonGrid $Train
}


# Get-RouteSourceLabel: Kurzbezeichnung fuer die tatsaechlich genutzte Quelle.
# Alte Savefiles mit 'OFFLINE / SIMULIERT' bleiben lesbar: Ihr genauer
# Offline-Grund war damals noch nicht gespeichert.
function Get-RouteSourceLabel($Route) {
    if ($null -eq $Route) { return 'UNBEKANNT' }

    $source = [string]$Route.Source

    if ($source -like 'ECHT:*') {
        return 'LIVE-API (Fahrplan)'
    }
    if ($source -like '*API-Fallback*') {
        return 'OFFLINE (API-Fallback)'
    }
    if ($source -like '*manuell*') {
        return 'OFFLINE (manuell)'
    }
    if ($source -like 'OFFLINE*') {
        return 'OFFLINE (simuliert)'
    }
    if ([string]::IsNullOrWhiteSpace($source)) {
        return 'UNBEKANNT'
    }

    return $source
}


# Show-Stage: Zeigt Streckenabschnitt, Halt, Baustelle, Verspätung und Datenquelle.
function Show-Stage($Game) {
    $stage = $Game.Route.Stages[$Game.StageIndex]
    Show-Subsection ('STRECKE {0}/{1}: {2}' -f ($Game.StageIndex + 1), @($Game.Route.Stages).Count, $stage.Name)

    $stationLabel = if ($stage.Station) { 'Ja' } else { 'Nein' }
    if ($null -ne $Game.Battle -and $null -ne $Game.Battle.Journey) {
        $stationLabel = if ([int]$Game.Battle.Journey.StationWindowTurn -eq
            [int]$Game.Battle.Turn) { 'Ja (Ankunft)' } else { 'Nein (unterwegs)' }
    }
    $constructionLabel = if ($stage.Construction) { 'Ja' } else { 'Nein' }

    # Die gewohnten Paare bleiben erhalten und werden bei Bedarf umgebrochen.
    Show-InlineFields -Fields @(
        ('Bahnhof: {0}' -f $stationLabel)
        ('Verspätung: {0} Min.' -f $stage.Delay)
    )
    Show-InlineFields -Fields @(
        ('Auslastungsstufe: {0}' -f $stage.Occupancy)
        ('Baustelle: {0}' -f $constructionLabel)
    )
    Show-InlineFields -Fields @(('Quelle: {0}' -f (Get-RouteSourceLabel $Game.Route)))
    Show-InlineFields -Fields @(('Zugformation: {0}' -f $Game.Route.FormationSource))

    # Der Fahrplan ist eine gespeicherte Momentaufnahme; der Zaehler
    # gehoert ausschliesslich zum aktuellen Kampf und wird mitgesichert.
    $stops = @($Game.Route.JourneyStops)
    if ($stops.Count -ge 2) {
        if ($null -eq $Game.Battle -or $null -eq $Game.Battle.Journey) {
            Say ('    Halteplan: {0} -> {1} ({2} Halte, gespeichert)' -f
                $stops[0].Name, $stops[$stops.Count - 1].Name, $stops.Count)
        }
        else {
            $journey = $Game.Battle.Journey
            if ([int]$journey.StationWindowTurn -eq [int]$Game.Battle.Turn) {
                Say ('    Am Bahnhof: {0} | Bahnhof-Joker diese Runde' -f
                    $stops[[int]$journey.CurrentStopIndex].Name)
            }
            elseif ($journey.Finished -or [int]$journey.NextStopIndex -ge $stops.Count) {
                Say ('    Endbahnhof erreicht: {0} | Kampf wird fortgesetzt' -f
                    $stops[$stops.Count - 1].Name)
            }
            else {
                Say ('    Nächster Halt: {0} | in {1} Zügen' -f
                    $stops[[int]$journey.NextStopIndex].Name,
                    $journey.TurnsToNextStop)
            }
        }
    }
}


# Halteplan-Anzeige: vorhandene Menueoptik, keine neue Tabelle.
# Die API-Snapshot-Zeiten sind informative Ausgangsdaten, die Spielzugzahl
# ist die tatsaechliche Regel fuer die naechste Ankunft.
function Show-JourneyStopList($Route) {
    $stops = @($Route.JourneyStops)
    if ($stops.Count -lt 2) {
        Say '    Klassische Strecke: Stationsangaben stehen in den Etappen.'
        return
    }

    Show-Subsection ('HALTEPLAN: {0} HALTE' -f $stops.Count)
    for ($index = 0; $index -lt $stops.Count; $index++) {
        $stop = $stops[$index]
        if ($index -eq 0) {
            $timing = 'Start'
        }
        else {
            $timing = ('nach {0} Zügen ab letztem Halt' -f $stop.TurnsFromPrevious)
        }
        Say ('    {0}. {1}   |   {2}' -f ($index + 1), $stop.Name, $timing)
    }
    Say '    Der Fahrplan bleibt für diesen Spielstand unverändert gespeichert.'
}


# Show-QuickTrainSummary: Nur für die nächste Entscheidung nötige Werte.
# Die ausführliche Formation ist weiter unter Zugstatus/Builder verfügbar.
function Show-QuickTrainSummary($Train) {
    $stats = Get-Stats $Train
    Say ('    {0} | CHF {1} | Energie {2}/{3}' -f
        $Train.Name, $Train.Money, $Train.Energy, $Train.MaxEnergy)
    Show-HealthBar 'HP' ([int]$Train.HP) ([int]$stats.MaxHP)
    Say ('    Angriff {0} | Passagiere {1}/{2} | Wagen {3}' -f
        $stats.Attack, $stats.Passengers, $stats.Capacity, @($Train.Wagons).Count)
}
