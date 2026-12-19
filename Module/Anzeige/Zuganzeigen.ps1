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


# Show-TrainStatLines: Einheitliche, beschriftete Werte in jeder Zugansicht.
# Es werden keine Tabellenueberschriften erzeugt, nur die Abstaende variieren.
function Show-TrainStatLines($Train, $Stats, [bool]$IncludeMoney = $false) {
    Show-InlineFields -Fields @(
        ('HP {0}/{1}' -f $Train.HP, $Stats.MaxHP)
        ('Angriff {0}' -f $Stats.Attack)
        ('Passagiere {0}/{1}' -f $Stats.Passengers, $Stats.Capacity)
    )

    $extraFields = @(
        ('Energie {0}/{1}' -f $Train.Energy, $Train.MaxEnergy)
        ('Essen {0}' -f $Train.Food)
    )
    if ($IncludeMoney) {
        $extraFields += ('Guthaben CHF {0}' -f $Train.Money)
    }
    Show-InlineFields -Fields $extraFields
}


# Show-WagonGrid: Die bisherigen "Wagen N: ..."-Zeilen bleiben erhalten.
# Laengere Bezeichnungen werden ohne feste Spaltenbreiten beruecksichtigt.
function Show-WagonGrid($Train) {
    $wagons = @($Train.Wagons)
    if ($wagons.Count -eq 0) {
        Say '    Keine Wagen vorhanden.'
        return
    }

    $names = @()
    $counts = @()
    foreach ($wagon in $wagons) {
        $names += [string](Wagon-Label $wagon)
        $counts += ('{0}/{1}' -f $wagon.Passengers, $wagon.Capacity)
    }

    $nameWidth = 0
    $countWidth = 0
    for ($index = 0; $index -lt $wagons.Count; $index++) {
        $nameWidth = [Math]::Max($nameWidth, $names[$index].Length)
        $countWidth = [Math]::Max($countWidth, $counts[$index].Length)
    }
    $numberWidth = ([string]$wagons.Count).Length

    for ($index = 0; $index -lt $wagons.Count; $index++) {
        $wagon = $wagons[$index]
        $number = ([string]($index + 1)).PadLeft($numberWidth)
        $name = $names[$index].PadRight($nameWidth)
        $count = $counts[$index].PadRight($countWidth)
        $status = if ($wagon.Derailed) { 'ENTGLEIST' } else { 'aktiv' }

        $fields = @(
            ('Wagen {0}: {1}' -f $number, $name)
            ('Passagiere {0}' -f $count)
            $status
        )
        if ($wagon.Derailed) {
            $fields += ('Wiederanhängen: {0}/{1} Aktionen' -f $wagon.RepairProgress, $wagon.RepairNeeded)
        }
        Show-InlineFields -Fields $fields
    }
}


# Show-BattleSummary: Spieler und Gegner bekommen dieselben Statuszeilen.
function Show-BattleSummary($Game) {
    $player = $Game.Player
    $enemy = $Game.Battle.Enemy

    Show-Subsection 'KAMPFSTATUS'
    Say ('    DU: {0} [{1}]' -f $player.Name, $player.Category)
    Show-TrainStatLines $player (Get-Stats $player)
    Say ''
    Say ('    GEGNER: {0} [{1}]' -f $enemy.Name, $enemy.Category)
    Show-TrainStatLines $enemy (Get-Stats $enemy)
}


# Show-DepotTrainSummary: Zug- und Wagenwerte im bisherigen Stil.
function Show-DepotTrainSummary($Train) {
    $stats = Get-Stats $Train
    Show-Subsection 'DEIN ZUG'
    Say ('    {0} [{1}]' -f $Train.Name, $Train.Category)
    Show-TrainStatLines $Train $stats $true
    Say ''
    Show-WagonGrid $Train

    if ($stats.Overcrowded -gt 0) {
        Say ('    Überfüllung: +{0} Passagiere; Angriffs-/Abwehrmalus' -f $stats.Overcrowded)
    }
}


# Show-Train: Ausfuehrlicher Zugstatus, derselbe Stil wie im Depot.
function Show-Train($Train) {
    $stats = Get-Stats $Train
    Say ('    {0} [{1}]' -f $Train.Name, $Train.Category)
    Show-TrainStatLines $Train $stats $true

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


# Show-Stage: Streckendetails mit flexiblen, beschrifteten Feldern.
function Show-Stage($Game) {
    $stage = $Game.Route.Stages[$Game.StageIndex]
    Show-Subsection ('STRECKE {0}/{1}: {2}' -f ($Game.StageIndex + 1), @($Game.Route.Stages).Count, $stage.Name)
    $stationLabel = if ($stage.Station) { 'Ja' } else { 'Nein' }
    $constructionLabel = if ($stage.Construction) { 'Ja' } else { 'Nein' }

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
}
