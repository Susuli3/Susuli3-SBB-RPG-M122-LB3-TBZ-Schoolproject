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
        return (Get-GameText 'Zuganzeigen.Spezialwagen')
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
        return (Get-GameText 'Zuganzeigen.UnbekannterPersonentyp')
    }
    return [string]$itemDefinition.Description
}


# Show-TrainValuesGrid: Die zwei vertrauten Statuszeilen bleiben erhalten.
# Die Abstaende zwischen Feldern werden je nach Fensterbreite berechnet.
function Show-TrainValuesGrid($Train, $Stats) {
    Show-InlineFields -Fields @(
        ((Get-GameText 'Zuganzeigen.Hp01') -f $Train.HP, $Stats.MaxHP)
        ((Get-GameText 'Zuganzeigen.Angriff0') -f $Stats.Attack)
        ((Get-GameText 'Zuganzeigen.Passagiere01') -f $Stats.Passengers, $Stats.Capacity)
    )

    Show-InlineFields -Fields @(
        ((Get-GameText 'Zuganzeigen.Energie01') -f $Train.Energy, $Train.MaxEnergy)
        ((Get-GameText 'Zuganzeigen.Essen0') -f $Train.Food)
        ((Get-GameText 'Zuganzeigen.GuthabenChf0') -f $Train.Money)
    )
}


# Show-WagonGrid: Alle Wagen verwenden DIESELBEN berechneten Spalten.
# Die Wageninformationen werden erst gesammelt und dann gemeinsam ausgerichtet.
function Show-WagonGrid($Train) {
    $wagons = @($Train.Wagons)

    if ($wagons.Count -eq 0) {
        Say (Get-GameText 'Zuganzeigen.KeineWagenVorhanden')
        return
    }

    $wagonRows = @()
    $wagonNumber = 1

    foreach ($wagon in $wagons) {
        $wagonStatus = if ($wagon.Derailed) { (Get-GameText 'Zuganzeigen.Entgleist') } else { (Get-GameText 'Zuganzeigen.Aktiv') }
        $repairText = (Get-GameText 'Zuganzeigen.WagenHp01') -f $wagon.HP, (Get-WagonMaximumHP $wagon)

        if ($wagon.Derailed) {
            $repairText += (Get-GameText 'Zuganzeigen.Wiederanhangen01Aktionen') -f $wagon.RepairProgress, $wagon.RepairNeeded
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

    Show-Subsection (Get-GameText 'Zuganzeigen.Kampfstatus')
    if ($player.VIPBoostAttacks -gt 0) {
        Say ((Get-GameText 'Zuganzeigen.VipSponsoringAktivNoch0Angriffe') -f $player.VIPBoostAttacks)
    }
    if ($player.FirstClassDisruptionAttacks -gt 0) {
        Say ((Get-GameText 'Zuganzeigen.KlassenchaosWirktAufDeine1KlasseNoch') -f $player.FirstClassDisruptionAttacks)
    }

    Say ((Get-GameText 'Zuganzeigen.Du01') -f $player.Name, $player.Category)
    Show-HealthBar 'HP' ([int]$player.HP) ([int]$playerStats.MaxHP)
    Show-InlineFields -Fields @(
        ((Get-GameText 'Zuganzeigen.Angriff0') -f $playerStats.Attack)
        ((Get-GameText 'Zuganzeigen.Passagiere01') -f $playerStats.Passengers, $playerStats.Capacity)
    )
    Show-InlineFields -Fields @(
        ((Get-GameText 'Zuganzeigen.Energie01') -f $player.Energy, $player.MaxEnergy)
        ((Get-GameText 'Zuganzeigen.Essen0') -f $player.Food)
    )

    Say ''
    Say ((Get-GameText 'Zuganzeigen.Gegner01') -f $enemy.Name, $enemy.Category)
    Show-HealthBar 'HP' ([int]$enemy.HP) ([int]$enemyStats.MaxHP)

    # Der Grundwert kommt aus der Wagenformation. Bei niedriger Spielerstufe
    # greift der Gegner schwaecher an, ohne die Formation selbst zu veraendern.
    $enemyAttackLabel = ((Get-GameText 'Zuganzeigen.Angriff0') -f $enemyStats.Attack)
    if ($EnemyAttackPercentage -lt 100) {
        $effectiveAttack = [Math]::Max(
            1, [int][Math]::Floor($enemyStats.Attack * $EnemyAttackPercentage / 100.0)
        )
        $enemyAttackLabel = ((Get-GameText 'Zuganzeigen.Angriff01Von2') -f
            $effectiveAttack, $EnemyAttackPercentage, $enemyStats.Attack)
    }

    Show-InlineFields -Fields @(
        $enemyAttackLabel
        ((Get-GameText 'Zuganzeigen.Passagiere01') -f $enemyStats.Passengers, $enemyStats.Capacity)
    )
    Show-InlineFields -Fields @(
        ((Get-GameText 'Zuganzeigen.Energie01') -f $enemy.Energy, $enemy.MaxEnergy)
        ((Get-GameText 'Zuganzeigen.Essen0') -f $enemy.Food)
    )
}


# Show-DepotTrainSummary: Zugansicht und Depot nutzen dieselben Wagenzeilen.
function Show-DepotTrainSummary($Train) {
    $stats = Get-Stats $Train

    Show-Subsection (Get-GameText 'Zuganzeigen.DeinZug')
    Say ('    {0} [{1}]' -f $Train.Name, $Train.Category)
    Show-TrainValuesGrid $Train $stats
    Say ''
    Show-WagonGrid $Train

    if ($stats.Overcrowded -gt 0) {
        Say ((Get-GameText 'Zuganzeigen.Uberfullung0PassagiereAngriffsAbwehrmalus') -f $stats.Overcrowded)
    }
}


# Show-Train: Detaillierte Anzeige verwendet dieselben Status- und Wagenfunktionen.
function Show-Train($Train) {
    $stats = Get-Stats $Train

    Say ('    {0} [{1}]' -f $Train.Name, $Train.Category)
    Show-TrainValuesGrid $Train $stats

    if ($stats.Overcrowded -gt 0) {
        Say ((Get-GameText 'Zuganzeigen.Uberfullt0PassagiereAngriffsAbwehrmalus') -f $stats.Overcrowded)
    }

    Say ''
    Say (Get-GameText 'Zuganzeigen.Wagen')
    Show-WagonGrid $Train
}


# Get-RouteSourceLabel: Kurzbezeichnung fuer die tatsaechlich genutzte Quelle.
# Alte Savefiles mit 'OFFLINE / SIMULIERT' bleiben lesbar: Ihr genauer
# Offline-Grund war damals noch nicht gespeichert.
function Get-RouteSourceLabel($Route) {
    if ($null -eq $Route) { return (Get-GameText 'Zuganzeigen.Unbekannt') }

    $source = [string]$Route.Source

    if ($source -like 'ECHT:*') {
        return (Get-GameText 'Zuganzeigen.LiveApiFahrplan')
    }
    if ($source -like '*API-Fallback*') {
        return (Get-GameText 'Zuganzeigen.OfflineApiFallback')
    }
    if ($source -like '*manuell*') {
        return (Get-GameText 'Zuganzeigen.OfflineManuell')
    }
    if ($source -like 'OFFLINE*') {
        return (Get-GameText 'Zuganzeigen.OfflineSimuliert')
    }
    if ([string]::IsNullOrWhiteSpace($source)) {
        return (Get-GameText 'Zuganzeigen.Unbekannt')
    }

    return $source
}


# Show-Stage: Zeigt Streckenabschnitt, Halt, Baustelle, Verspätung und Datenquelle.
function Show-Stage($Game) {
    $stage = $Game.Route.Stages[$Game.StageIndex]
    Show-Subsection ((Get-GameText 'Zuganzeigen.Strecke012') -f ($Game.StageIndex + 1), @($Game.Route.Stages).Count, $stage.Name)

    $stationLabel = if ($stage.Station) { (Get-GameText 'Zuganzeigen.Ja') } else { (Get-GameText 'Zuganzeigen.Nein') }
    if ($null -ne $Game.Battle -and $null -ne $Game.Battle.Journey) {
        $stationLabel = if ([int]$Game.Battle.Journey.StationWindowTurn -eq
            [int]$Game.Battle.Turn) { (Get-GameText 'Zuganzeigen.JaAnkunft') } else { (Get-GameText 'Zuganzeigen.NeinUnterwegs') }
    }
    $constructionLabel = if ($stage.Construction) { (Get-GameText 'Zuganzeigen.Ja') } else { (Get-GameText 'Zuganzeigen.Nein') }

    # Die gewohnten Paare bleiben erhalten und werden bei Bedarf umgebrochen.
    Show-InlineFields -Fields @(
        ((Get-GameText 'Zuganzeigen.Bahnhof0') -f $stationLabel)
        ((Get-GameText 'Zuganzeigen.Verspatung0Min') -f $stage.Delay)
    )
    Show-InlineFields -Fields @(
        ((Get-GameText 'Zuganzeigen.Auslastungsstufe0') -f $stage.Occupancy)
        ((Get-GameText 'Zuganzeigen.Baustelle0') -f $constructionLabel)
    )
    Show-InlineFields -Fields @(((Get-GameText 'Zuganzeigen.Quelle0') -f (Get-RouteSourceLabel $Game.Route)))
    Show-InlineFields -Fields @(((Get-GameText 'Zuganzeigen.Zugformation0') -f $Game.Route.FormationSource))

    # Der Fahrplan ist eine gespeicherte Momentaufnahme; der Zaehler
    # gehoert ausschliesslich zum aktuellen Kampf und wird mitgesichert.
    $stops = @($Game.Route.JourneyStops)
    if ($stops.Count -ge 2) {
        if ($null -eq $Game.Battle -or $null -eq $Game.Battle.Journey) {
            Say ((Get-GameText 'Zuganzeigen.Halteplan012HalteGespeichert') -f
                $stops[0].Name, $stops[$stops.Count - 1].Name, $stops.Count)
        }
        else {
            $journey = $Game.Battle.Journey
            if ([int]$journey.StationWindowTurn -eq [int]$Game.Battle.Turn) {
                Say ((Get-GameText 'Zuganzeigen.AmBahnhof0BahnhofJokerDieseRunde') -f
                    $stops[[int]$journey.CurrentStopIndex].Name)
            }
            elseif ($journey.Finished -or [int]$journey.NextStopIndex -ge $stops.Count) {
                Say ((Get-GameText 'Zuganzeigen.EndbahnhofErreicht0KampfWirdFortgesetzt') -f
                    $stops[$stops.Count - 1].Name)
            }
            else {
                Say ((Get-GameText 'Zuganzeigen.NachsterHalt0In1Zugen') -f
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
        Say (Get-GameText 'Zuganzeigen.KlassischeStreckeStationsangabenStehenInDenEtappen')
        return
    }

    Show-Subsection ((Get-GameText 'Zuganzeigen.Halteplan0Halte') -f $stops.Count)
    for ($index = 0; $index -lt $stops.Count; $index++) {
        $stop = $stops[$index]
        if ($index -eq 0) {
            $timing = (Get-GameText 'Zuganzeigen.FahrplanStart')
        }
        else {
            $timing = ((Get-GameText 'Zuganzeigen.Nach0ZugenAbLetztemHalt') -f $stop.TurnsFromPrevious)
        }
        Say ('    {0}. {1}   |   {2}' -f ($index + 1), $stop.Name, $timing)
    }
    Say (Get-GameText 'Zuganzeigen.DerFahrplanBleibtFurDiesenSpielstandUnverandert')
}


# Show-QuickTrainSummary: Nur für die nächste Entscheidung nötige Werte.
# Die ausführliche Formation ist weiter unter Zugstatus/Builder verfügbar.
function Show-QuickTrainSummary($Train) {
    $stats = Get-Stats $Train
    Say ((Get-GameText 'Zuganzeigen.0Chf1Energie23') -f
        $Train.Name, $Train.Money, $Train.Energy, $Train.MaxEnergy)
    Show-HealthBar 'HP' ([int]$Train.HP) ([int]$stats.MaxHP)
    Say ((Get-GameText 'Zuganzeigen.Angriff0Passagiere12Wagen3') -f
        $stats.Attack, $stats.Passengers, $stats.Capacity, @($Train.Wagons).Count)
}
