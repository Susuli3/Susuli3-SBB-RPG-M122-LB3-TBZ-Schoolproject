#requires -Version 5.1
<#
Zuganzeigen.ps1 - Zug- und Streckenanzeigen
Formatiert Status, Wagen, Passagiere und Streckeninformationen.

Diese Implementierungsdatei wird von Anzeige.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Wagon-Label: Ersetzt interne englische Wagen-Typen durch lesbare deutsche Bezeichnungen.
function Wagon-Label($Wagon) {
    # Der sichtbare Name wird aus derselben Vorlage wie Kapazitaet und Preis gelesen.
    $wagonDefinition = Get-WagonDefinition ([string]$Wagon.Kind)
    if ($null -ne $wagonDefinition) {
        $name = [string]$wagonDefinition.Name
    }
    else {
        $name = [string]$Wagon.Kind
    }
    if ([int]$Wagon.Decks -gt 1) { $name += ' (Doppelstock)' }
    return $name
}


# Wagon-EffectText: Liefert die Beschreibung eines Wagen-Effekts für das Depot.
function Wagon-EffectText($Wagon) {
    switch ($Wagon.Kind) {
        'Second' {
            if ([int]$Wagon.Decks -gt 1) {
                return 'Viele Plätze, viel HP, wenig Schaden. Doppelstock = extra Kapazität.'
            }
            return 'Viele Plätze, viel HP, wenig Schaden.'
        }
        'First' {
            if ([int]$Wagon.Decks -gt 1) {
                return 'Weniger Plätze, dafür hoher Schaden. Doppelstock = mehr Komfort-Plätze.'
            }
            return 'Weniger Plätze, dafür hoher Schaden.'
        }
        'Restaurant' {
            return 'Produziert pro eigener Runde 1 Essen. Essen heilt im Kampf.'
        }
        default { return 'Spezialwagen.' }
    }
}


# Person-ItemDescription: Erklärt die zwei derzeitigen Verbrauchsgegenstände für Passagiergruppen.
function Person-ItemDescription([string]$Code) {
    $itemDefinition = Get-PassengerItemDefinition $Code
    if ($null -eq $itemDefinition) {
        return 'Unbekannter Personentyp.'
    }
    return [string]$itemDefinition.Description
}


# Show-TrainValuesGrid: Einheitliche Werte-Spalten fuer alle Zugansichten.
# Die Spaltenbreite passt sich an die aktuellen Werte an.
function Show-TrainValuesGrid($Train, $Stats) {
    # Dieselbe vertraute Statuszeile fuer Depot und Zugansicht.
    # Bei schmalem Fenster werden ganze Felder in weitere Zeilen verschoben.
    Show-InlineFields -Fields @(
        ('HP {0}/{1}' -f $Train.HP, $Stats.MaxHP)
        ('Angriff {0}' -f $Stats.Attack)
        ('Passagiere {0}/{1}' -f $Stats.Passengers, $Stats.Capacity)
        ('Energie {0}/{1}' -f $Train.Energy, $Train.MaxEnergy)
        ('Essen {0}' -f $Train.Food)
        ('Guthaben CHF {0}' -f $Train.Money)
    )
}


# Show-WagonGrid: Alle Wagen erscheinen in demselben Spaltenraster.
# Beim Reparaturstatus wird die zusaetzliche Spalte nur bei Bedarf angezeigt.
function Show-WagonGrid($Train) {
    $wagons = @($Train.Wagons)
    if ($wagons.Count -eq 0) {
        Say '    Keine Wagen vorhanden.'
        return
    }

    # Alle Wagentypen werden nur fuer die optische Ausrichtung ausgemessen.
    # Keine Tabellenkoepfe und keine Aenderungen an den Wagenobjekten.
    $wagonNameWidth = 0
    foreach ($wagon in $wagons) {
        $wagonNameWidth = [Math]::Max($wagonNameWidth, (Wagon-Label $wagon).Length)
    }
    $numberWidth = ([string]$wagons.Count).Length

    $wagonNumber = 1
    foreach ($wagon in $wagons) {
        $status = if ($wagon.Derailed) { 'ENTGLEIST' } else { 'aktiv' }
        $wagonText = 'Wagen ' + ([string]$wagonNumber).PadLeft($numberWidth) + ':'
        $nameText = (Wagon-Label $wagon).PadRight($wagonNameWidth)
        $fields = @(
            ($wagonText + ' ' + $nameText)
            ('Passagiere {0}/{1}' -f $wagon.Passengers, $wagon.Capacity)
            $status
        )

        if ($wagon.Derailed) {
            $fields += ('Wiederanhängen {0}/{1} Aktionen' -f $wagon.RepairProgress, $wagon.RepairNeeded)
        }

        Show-InlineFields -Fields $fields
        $wagonNumber++
    }
}


# Show-BattleSummary: Spieler und Gegner in einem gemeinsamen Tabellenraster.
function Show-BattleSummary($Game) {
    $player = $Game.Player
    $enemy = $Game.Battle.Enemy
    $playerStats = Get-Stats $player
    $enemyStats = Get-Stats $enemy

    Show-Subsection 'KAMPFSTATUS'

    Say ('    DU: {0} [{1}]' -f $player.Name, $player.Category)
    Show-InlineFields -Fields @(
        ('HP {0}/{1}' -f $player.HP, $playerStats.MaxHP)
        ('Angriff {0}' -f $playerStats.Attack)
        ('Passagiere {0}/{1}' -f $playerStats.Passengers, $playerStats.Capacity)
        ('Energie {0}/{1}' -f $player.Energy, $player.MaxEnergy)
        ('Essen {0}' -f $player.Food)
    )

    Say ('    GEGNER: {0} [{1}]' -f $enemy.Name, $enemy.Category)
    Show-InlineFields -Fields @(
        ('HP {0}/{1}' -f $enemy.HP, $enemyStats.MaxHP)
        ('Angriff {0}' -f $enemyStats.Attack)
        ('Passagiere {0}/{1}' -f $enemyStats.Passengers, $enemyStats.Capacity)
        ('Energie {0}/{1}' -f $enemy.Energy, $enemy.MaxEnergy)
        ('Essen {0}' -f $enemy.Food)
    )
}


# Show-DepotTrainSummary: Dieselbe Werte- und Wagenanzeige wie beim Zugstatus.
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


# Show-Train: Detaillierte Zuganzeige mit denselben Spalten wie im Depot.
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
    $constructionLabel = if ($stage.Construction) { 'Ja' } else { 'Nein' }

    # Keine neue Merkmal/Wert-Tabelle: nur die urspruenglichen beschrifteten
    # Wertezeilen. Lange Quellenangaben bleiben vollstaendig sichtbar.
    $fields = @(
        ('Bahnhof: {0}' -f $stationLabel)
        ('Verspätung: {0} Min.' -f $stage.Delay)
        ('Auslastungsstufe: {0}' -f $stage.Occupancy)
        ('Baustelle: {0}' -f $constructionLabel)
        ('Quelle: {0}' -f (Get-RouteSourceLabel $Game.Route))
        ('Zugformation: {0}' -f $Game.Route.FormationSource)
    )
    foreach ($field in $fields) {
        Show-InlineFields -Fields @($field)
    }
}
