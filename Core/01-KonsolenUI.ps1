#requires -Version 5.1
<#
KONSOLEN-OBERFLÄCHE / ANZEIGE
Alles, was im Terminal angezeigt oder vom Benutzer eingegeben wird.
Hier keine Kampfregeln verändern: Ausgabe und Spielregeln bleiben getrennt.
Clear-ScreenSafe wird nur von Main/Kampf/Depot aufgerufen, nicht von Tests.
#>

# Say: Gibt eine Textzeile aus; gemeinsame Ausgabestelle für alle Spielbereiche.
function Say([string]$Message) { Write-Host $Message }

# Clear-ScreenSafe: Räumt das Terminal. try/catch verhindert Absturz in nicht-interaktiven Hosts.
function Clear-ScreenSafe { try { Clear-Host } catch {} }

# Show-Section: Zeigt eine grosse Überschrift als Bereichstrennung.
function Show-Section([string]$Title) {
    Say ''
    Say ('=' * 72)
    Say ('  ' + $Title)
    Say ('=' * 72)
}

# Show-Subsection: Zeigt eine kleine Überschrift für Informationen innerhalb einer Ansicht.
function Show-Subsection([string]$Title) {
    Say ''
    Say ('  ' + $Title)
    Say ('  ' + ('-' * 58))
}

# Show-MenuOption: Stellt eine auswählbare Menüoption einheitlich dar.
function Show-MenuOption([string]$Key, [string]$Description) {
    Say ('    [{0}] {1}' -f $Key, $Description)
}

# Pause-Info: Wartet auf Enter, damit eine Meldung vor der nächsten Ansicht lesbar bleibt.
function Pause-Info([string]$Message = 'Weiter mit ENTER') { Read-Host $Message | Out-Null }

# Add-GameLog: Speichert eine neue Spielmeldung vorne im Verlauf; höchstens zehn bleiben.
function Add-GameLog($Game, [string]$Message) {
    if ($null -eq $Game) { return }
    if ($null -eq $Game.EventLog) { $Game | Add-Member -NotePropertyName EventLog -NotePropertyValue @() -Force }
    $Game.EventLog = @($Message) + @($Game.EventLog | Select-Object -First 9)
}

# Show-RecentLog: Zeigt die vier aktuellsten Spielereignisse (z.B. Kauf oder Angriff).
function Show-RecentLog($Game, [int]$Count = 4) {
    if ($null -eq $Game -or $null -eq $Game.EventLog -or @($Game.EventLog).Count -eq 0) { return }
    Show-Subsection 'LETZTE MELDUNGEN'
    foreach ($entry in @($Game.EventLog | Select-Object -First $Count)) { Say ('    - ' + $entry) }
}

# Add-EnemyLog: Separater Verlauf der Gegneraktionen (maximal 10 Nachrichten).
function Add-EnemyLog($Game, [string]$Message) {
    if ($null -eq $Game) { return }
    if ($null -eq $Game.PSObject.Properties['EnemyEventLog']) {
        $Game | Add-Member -NotePropertyName EnemyEventLog -NotePropertyValue @()
    }
    $Game.EnemyEventLog = @($Message) + @($Game.EnemyEventLog | Select-Object -First 9)
}

# Show-BattleLogs: Spieler- und Gegneraktionen jeweils mit eigener Überschrift.
# Maximal zwei pro Zug halten die Kampfoberfläche kompakt.
function Show-BattleLogs($Game) {
    Show-Subsection 'LETZTE MELDUNGEN - DEIN ZUG'
    $spielerMeldungen = @($Game.EventLog | Select-Object -First 2)
    if ($spielerMeldungen.Count -eq 0) { Say '    (noch keine)' }
    else { foreach ($meldung in $spielerMeldungen) { Say ('    - ' + $meldung) } }
    Show-Subsection 'LETZTE MELDUNGEN - GEGNER'
    $gegnerMeldungen = @($Game.EnemyEventLog | Select-Object -First 2)
    if ($gegnerMeldungen.Count -eq 0) { Say '    (noch keine)' }
    else { foreach ($meldung in $gegnerMeldungen) { Say ('    - ' + $meldung) } }
}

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

# Read-Choice: Liest eine Eingabe, entfernt Leerzeichen und macht sie gross für das switch.
function Read-Choice([string]$Prompt) {
    $answer = Read-Host $Prompt
    return ([string]$answer).Trim().ToUpperInvariant()
}
