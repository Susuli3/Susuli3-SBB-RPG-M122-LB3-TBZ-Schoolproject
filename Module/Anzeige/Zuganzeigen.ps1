#requires -Version 5.1
<#
Zuganzeigen.ps1 - Konsolenanzeige und Logs. Keine Kampfregeln und kein Speichern.
Diese Datei wird nur von Anzeige.psm1 geladen. Nicht direkt starten.
#>

# Wagon-Label: Ersetzt interne englische Wagen-Typen durch lesbare deutsche Bezeichnungen.
function Wagon-Label($Wagon) {
    $name = switch ($Wagon.Kind) { 'Second' { '2. Klasse' } 'First' { '1. Klasse' } 'Restaurant' { 'Restaurant' } default { $Wagon.Kind } }
    if ([int]$Wagon.Decks -gt 1) { $name += ' (Doppelstock)' }
    return $name
}


# Wagon-EffectText: Liefert die Beschreibung eines Wagen-Effekts für das Depot.
function Wagon-EffectText($Wagon) {
    switch ($Wagon.Kind) {
        'Second' {
            if ([int]$Wagon.Decks -gt 1) { return 'Viele Plätze, viel HP, wenig Schaden. Doppelstock = extra Kapazität.' }
            return 'Viele Plätze, viel HP, wenig Schaden.'
        }
        'First' {
            if ([int]$Wagon.Decks -gt 1) { return 'Weniger Plätze, dafür hoher Schaden. Doppelstock = mehr Komfort-Plätze.' }
            return 'Weniger Plätze, dafür hoher Schaden.'
        }
        'Restaurant' { return 'Produziert pro eigener Runde 1 Essen. Essen heilt im Kampf.' }
        default { return 'Spezialwagen.' }
    }
}


# Person-ItemDescription: Erklärt die zwei derzeitigen Verbrauchsgegenstände für Passagiergruppen.
function Person-ItemDescription([string]$Code) {
    switch ($Code) {
        'S' { return 'Schülergruppe: füllt einen aktiven 2.-Klasse-Wagen mit bis zu 6 Passagieren.' }
        'V' { return 'VIP-Gruppe: füllt einen aktiven 1.-Klasse-Wagen mit bis zu 4 Passagieren.' }
        default { return 'Unbekannter Personentyp.' }
    }
}


# Show-BattleSummary: Zeigt Spieler- und Gegnerwerte automatisch im Kampf, ohne eigene Statuswahl.
function Show-BattleSummary($Game) {
    # Mehrere kurze Zeilen vermeiden horizontalen Umbruch in schmalen Terminals.
    $spieler = $Game.Player
    $gegner = $Game.Battle.Enemy
    $spielerWerte = Get-Stats $spieler
    $gegnerWerte = Get-Stats $gegner
    Show-Subsection 'KAMPFSTATUS'
    Say ('    DU:     {0} [{1}]' -f $spieler.Name, $spieler.Category)
    Say ('      HP {0}/{1} | ATK {2} | Passagiere {3}/{4}' -f $spieler.HP,$spielerWerte.MaxHP,$spielerWerte.Attack,$spielerWerte.Passengers,$spielerWerte.Capacity)
    Say ('      Energie {0}/{1} | Essen {2}' -f $spieler.Energy,$spieler.MaxEnergy,$spieler.Food)
    Say ('')
	Say ('    GEGNER: {0} [{1}]' -f $gegner.Name, $gegner.Category)
    Say ('      HP {0}/{1} | ATK {2} | Passagiere {3}/{4}' -f $gegner.HP,$gegnerWerte.MaxHP,$gegnerWerte.Attack,$gegnerWerte.Passengers,$gegnerWerte.Capacity)
    Say ('      Energie {0}/{1} | Essen {2}' -f $gegner.Energy,$gegner.MaxEnergy,$gegner.Food)
}


# Show-DepotTrainSummary: Zeigt den Zug im Depot platzsparend und listet die Wagen kurz auf.
function Show-DepotTrainSummary($Train) {
    $stats = Get-Stats $Train
    Show-Subsection 'DEIN ZUG'
    Say ('    {0} [{1}]   CHF {2}   HP {3}/{4}   ATK {5}   Passagiere {6}/{7}   EN {8}/{9}   Food {10}' -f $Train.Name,$Train.Category,$Train.Money,$Train.HP,$stats.MaxHP,$stats.Attack,$stats.Passengers,$stats.Capacity,$Train.Energy,$Train.MaxEnergy,$Train.Food)
    $labels = @()
    $i = 1
    foreach ($w in @($Train.Wagons)) {
        $status = if ($w.Derailed) { 'ENTGLEIST' } else { 'ok' }
        $labels += ('{0}:{1} {2}/{3} {4}' -f $i,(Wagon-Label $w),$w.Passengers,$w.Capacity,$status)
        $i++
    }
    if ($labels.Count -gt 0) { Say ('    Wagen: ' + ($labels -join '  |  ')) }
    if ($stats.Overcrowded -gt 0) { Say ('    Überfüllung: +' + $stats.Overcrowded + ' Passagiere -> Angriffs-/Abwehrmalus') }
}


# Show-Train: Detaillierte Zuganzeige: HP, Schaden, Passagiere, Energie und Wagen.
function Show-Train($Train) {

    $stats = Get-Stats $Train
    Say ('    {0}  [{1}]' -f $Train.Name, $Train.Category)
    Say ('      HP         {0,4} / {1,-4}    Angriff    {2}' -f $Train.HP,$stats.MaxHP,$stats.Attack)
    Say ('      Passagiere {0,4} / {1,-4}    Energie    {2}/{3}' -f $stats.Passengers,$stats.Capacity,$Train.Energy,$Train.MaxEnergy)
    Say ('      Essen      {0,4}           Geld       CHF {1}' -f $Train.Food,$Train.Money)
    if ($stats.Overcrowded -gt 0) {
        Say ('      ! ÜBERFÜLLT: +{0} Passagiere; Angriffs-/Abwehrmalus' -f $stats.Overcrowded)
    }
    Say ''
    Say '      WAGEN'
    $idx = 0
    foreach ($w in @($Train.Wagons)) {
        $status = if ($w.Derailed) { 'ENTGLEIST' } else { 'aktiv' }
        Say ('        [{0}] {1} - {2}' -f ($idx + 1),(Wagon-Label $w),$status)
        Say ('            Passagiere: {0}/{1}' -f $w.Passengers,$w.Capacity)
        if ($w.Derailed) {
            Say ('            Wiederanhängen: {0}/{1} Aktionen' -f $w.RepairProgress,$w.RepairNeeded)
        }
        $idx++
    }
}


# Show-Stage: Zeigt Streckenabschnitt, Halt, Baustelle, Verspätung und Datenquelle.
function Show-Stage($Game) {
    $stage = $Game.Route.Stages[$Game.StageIndex]
    Show-Subsection ('STRECKE {0}/{1}: {2}' -f ($Game.StageIndex+1),@($Game.Route.Stages).Count,$stage.Name)
    $stationLabel = if ($stage.Station) { 'Ja' } else { 'Nein' }
    $constructionLabel = if ($stage.Construction) { 'Ja' } else { 'Nein' }
    Say ('    Bahnhof: {0}   |   Verspätung: {1} Min.' -f $stationLabel,$stage.Delay)
    Say ('    Auslastungsstufe: {0}   |   Baustelle: {1}' -f $stage.Occupancy,$constructionLabel)
    Say ('    Quelle: {0}' -f $Game.Route.Source)
    Say ('    Zugformation: {0}' -f $Game.Route.FormationSource)
}

