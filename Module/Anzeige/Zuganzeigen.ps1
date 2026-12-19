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


# Show-BattleSummary: Zeigt Spieler- und Gegnerwerte automatisch im Kampf, ohne eigene Statuswahl.
function Show-BattleSummary($Game) {
    # Mehrere kurze Zeilen vermeiden horizontalen Umbruch in schmalen Terminals.
    $spieler = $Game.Player
    $gegner = $Game.Battle.Enemy
    $spielerWerte = Get-Stats $spieler
    $gegnerWerte = Get-Stats $gegner
    Show-Subsection 'KAMPFSTATUS'
    Say ('    DU:     {0} [{1}]' -f $spieler.Name, $spieler.Category)
    Say ('      HP {0}/{1} | ATK {2} | Passagiere {3}/{4}' -f $spieler.HP,
        $spielerWerte.MaxHP, $spielerWerte.Attack,
        $spielerWerte.Passengers, $spielerWerte.Capacity)
    Say ('      Energie {0}/{1} | Essen {2}' -f $spieler.Energy,$spieler.MaxEnergy,$spieler.Food)
    Say ('')
    Say ('    GEGNER: {0} [{1}]' -f $gegner.Name, $gegner.Category)
    Say ('      HP {0}/{1} | ATK {2} | Passagiere {3}/{4}' -f $gegner.HP,
        $gegnerWerte.MaxHP, $gegnerWerte.Attack,
        $gegnerWerte.Passengers, $gegnerWerte.Capacity)
    Say ('      Energie {0}/{1} | Essen {2}' -f $gegner.Energy,$gegner.MaxEnergy,$gegner.Food)
}


# Show-DepotTrainSummary: Zeigt den Zug im Depot platzsparend und listet die Wagen kurz auf.
function Show-DepotTrainSummary($Train) {
    $stats = Get-Stats $Train
    Show-Subsection 'DEIN ZUG'

    # Die wichtigsten Werte auf kurze Zeilen verteilen, statt ein einziges
    # langes Statusband auf kleinen PowerShell-Fenstern umbrechen zu lassen.
    Say ('    {0} [{1}]   |   CHF {2}' -f $Train.Name, $Train.Category, $Train.Money)
    Say ('    HP {0}/{1}   |   ATK {2}   |   Passagiere {3}/{4}' -f
        $Train.HP, $stats.MaxHP, $stats.Attack,
        $stats.Passengers, $stats.Capacity)
    Say ('    Energie {0}/{1}   |   Essen {2}' -f
        $Train.Energy, $Train.MaxEnergy, $Train.Food)

    # Die Wagen werden einzeln gelistet, damit auch lange Wagenbezeichnungen
    # und mehr als drei Wagen nicht zu einer unlesbaren Zeile werden.
    $wagonNumber = 1
    foreach ($wagon in @($Train.Wagons)) {
        $status = if ($wagon.Derailed) { 'ENTGLEIST' } else { 'aktiv' }
        Say ('    Wagen {0}: {1}   |   Passagiere {2}/{3}   |   {4}' -f
            $wagonNumber, (Wagon-Label $wagon),
            $wagon.Passengers, $wagon.Capacity, $status)
        $wagonNumber++
    }

    if ($stats.Overcrowded -gt 0) {
        Say ('    Überfüllung: +{0} Passagiere; Angriffs-/Abwehrmalus' -f $stats.Overcrowded)
    }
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
    $wagonIndex = 0
    foreach ($wagon in @($Train.Wagons)) {
        $status = if ($wagon.Derailed) { 'ENTGLEIST' } else { 'aktiv' }
        Say ('        [{0}] {1} - {2}' -f ($wagonIndex + 1),(Wagon-Label $wagon),$status)
        Say ('            Passagiere: {0}/{1}' -f $wagon.Passengers,$wagon.Capacity)
        if ($wagon.Derailed) {
            Say ('            Wiederanhängen: {0}/{1} Aktionen' -f $wagon.RepairProgress,$wagon.RepairNeeded)
        }
        $wagonIndex++
    }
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
    Show-Subsection ('STRECKE {0}/{1}: {2}' -f ($Game.StageIndex+1),@($Game.Route.Stages).Count,$stage.Name)
    $stationLabel = if ($stage.Station) { 'Ja' } else { 'Nein' }
    $constructionLabel = if ($stage.Construction) { 'Ja' } else { 'Nein' }
    Say ('    Bahnhof: {0}   |   Verspätung: {1} Min.' -f $stationLabel,$stage.Delay)
    Say ('    Auslastungsstufe: {0}   |   Baustelle: {1}' -f $stage.Occupancy,$constructionLabel)
    Say ('    Quelle: {0}' -f (Get-RouteSourceLabel $Game.Route))
    Say ('    Zugformation: {0}' -f $Game.Route.FormationSource)
}
