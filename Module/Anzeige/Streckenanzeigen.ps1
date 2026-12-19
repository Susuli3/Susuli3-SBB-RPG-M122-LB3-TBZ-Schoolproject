#requires -Version 7.6
# Streckenquelle, Etappen und Halteplan.

# Get-RouteSourceLabel: Kurzbezeichnung fuer die tatsaechlich genutzte Quelle.
# Alte Savefiles mit 'OFFLINE / SIMULIERT' bleiben lesbar: Ihr genauer
# Offline-Grund war damals noch nicht gespeichert.
function Get-RouteSourceLabel($Route) {
    if ($null -eq $Route) { return (Get-GameText 'Zuganzeigen.Unbekannt') }

    $source = [string]$Route.Source

    if ($source -eq 'OFFLINE / WELTKARTE') { return (Get-GameText 'Weltkarte.Quelle') }
    if ($source -like 'CACHE:*') { return 'CACHE · Fahrplan (bis 5 Min.)' }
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
        ((Get-GameText 'Zuganzeigen.Auslastungsstufe0') -f $stage.Occupancy)
        ((Get-GameText 'Zuganzeigen.Baustelle0') -f $constructionLabel)
        ((Get-GameText 'Zuganzeigen.Quelle0') -f (Get-RouteSourceLabel $Game.Route))
        ((Get-GameText 'Zuganzeigen.Zugformation0') -f $Game.Route.FormationSource)
    )

    # Der Fahrplan ist eine gespeicherte Momentaufnahme; der Zaehler
    # gehoert ausschliesslich zum aktuellen Kampf und wird mitgesichert.
    $stops = @($Game.Route.JourneyStops)
    if ($stops.Count -ge 2) {
        if ($null -ne $Game.Battle -and $null -ne $Game.Battle.Journey) {
            $journeyIndex = [int]$Game.Battle.Journey.CurrentStopIndex
            $firstVisibleStop = [Math]::Max(0, $journeyIndex - 1)
            $lastVisibleStop = [Math]::Min($stops.Count - 1, $journeyIndex + 2)
            $stopFields = @(if ($firstVisibleStop -gt 0) { Get-GameText 'Visual.HalteAuslassung' }
            for ($stopIndex = $firstVisibleStop; $stopIndex -le $lastVisibleStop; $stopIndex++) {
                $marker = if ($stopIndex -lt $journeyIndex) { '■' } elseif ($stopIndex -eq $journeyIndex) { '◆' } else { '□' }
                $marker + ' ' + $stops[$stopIndex].Name
            }
            if ($lastVisibleStop -lt $stops.Count - 1) { Get-GameText 'Visual.HalteAuslassung' })
            # Format-InlineFields rechnet ohne ANSI; Marker erst danach einfärben.
            foreach ($routeLine in @(Format-InlineFields -Fields $stopFields -Indent 2)) {
                $routeLine = $routeLine.Replace('■',(Format-CuiAccent '■' 'Gesundheit')).Replace('◆',(Format-CuiAccent '◆' 'Warnung')).Replace('□',(Format-CuiAccent '□' 'NebenText'))
                Write-GameMessage $routeLine
            }
        }
        if ($null -eq $Game.Battle -or $null -eq $Game.Battle.Journey) {
            Write-GameMessage ((Get-GameText 'Zuganzeigen.Halteplan012HalteGespeichert') -f
                $stops[0].Name, $stops[$stops.Count - 1].Name, $stops.Count)
        }
        else {
            $journey = $Game.Battle.Journey
            if ([int]$journey.StationWindowTurn -eq [int]$Game.Battle.Turn) {
                Write-GameMessage ((Get-GameText 'Zuganzeigen.AmBahnhof0BahnhofJokerDieseRunde') -f
                    $stops[[int]$journey.CurrentStopIndex].Name)
            }
            elseif ($journey.Finished -or [int]$journey.NextStopIndex -ge $stops.Count) {
                Write-GameMessage ((Get-GameText 'Zuganzeigen.EndbahnhofErreicht0KampfWirdFortgesetzt') -f
                    $stops[$stops.Count - 1].Name)
            }
            else {
                Write-GameMessage ((Get-GameText 'Zuganzeigen.NachsterHalt0In1Zugen') -f
                    $stops[[int]$journey.NextStopIndex].Name,
                    $journey.TurnsToNextStop)
            }
        }
    }
}


# Halteplan-Anzeige: vorhandene Menueoptik, keine neue Tabelle.
# Echte Fahrplanzeiten und komprimierte Kampfrunden bleiben getrennt.
function Show-JourneyStopList($Route) {
    $stops = @($Route.JourneyStops)
    if ($stops.Count -lt 2) {
        Write-GameMessage (Get-GameText 'Zuganzeigen.KlassischeStreckeStationsangabenStehenInDenEtappen')
        return
    }

    Show-Subsection ((Get-GameText 'Zuganzeigen.Halteplan0Halte') -f $stops.Count)
    $schedule = @(Get-CompressedJourneySchedule $Route)
    for ($index = 0; $index -lt $stops.Count; $index++) {
        $stop = $stops[$index]
        if ($index -eq 0) {
            $timing = (Get-GameText 'Zuganzeigen.FahrplanStart')
        }
        elseif ($schedule.Count) {
            $timing = 'Ankunft nach Runde ' + $schedule[$index-1]
        }
        else {
            $timing = ((Get-GameText 'Zuganzeigen.Nach0ZugenAbLetztemHalt') -f $stop.TurnsFromPrevious)
        }
        $times = @(
            if ([string]$stop.Arrival -match 'T(\d{2}:\d{2})') { 'An ' + $Matches[1] }
            if ([string]$stop.Departure -match 'T(\d{2}:\d{2})') { 'Ab ' + $Matches[1] }
        )
        if ($times.Count) { $timing += ' · ' + ($times -join ' / ') }
        Write-GameMessage ((Format-CuiAccent '    ◆' 'Auswahl') + (' {0}. {1}   |   {2}' -f ($index + 1), $stop.Name, $timing))
    }
    Write-GameMessage (Get-GameText 'Zuganzeigen.DerFahrplanBleibtFurDiesenSpielstandUnverandert')
}
