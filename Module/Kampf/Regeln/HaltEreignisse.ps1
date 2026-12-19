#requires -Version 7.6
<#
HaltEreignisse.ps1 - Rundenbasiertes Ankommen an Bahnhöfen.

Route.JourneyStops ist eine unveraenderte Momentaufnahme des Fahrplans.
Battle.Journey speichert nur den aktuellen Fortschritt und wird mit dem
Kampf automatisch in JSON gesichert. Alte dreiteilige Strecken ohne
JourneyStops nutzen weiter ihre bisherigen Stationsregeln.
#>

function New-BattleJourney($Route) {
    $stops = @($Route.JourneyStops)
    if ($stops.Count -lt 2) { return $null }
    # Eine gewonnene Begegnung beendet den Kampf, aber nicht automatisch
    # eine lange Fahrt. Der nächste Kampf setzt den gespeicherten Countdown fort.
    if ($null -ne $Route.PSObject.Properties['JourneyProgress'] -and $Route.JourneyProgress) {
        $resume = $Route.JourneyProgress.PSObject.Copy()
        $resume.StationWindowTurn = [int]($resume.TurnsToNextStop -le 0)
        $resume.Finished = $false
        return $resume
    }

    return [pscustomobject]@{
        CurrentStopIndex  = 0
        NextStopIndex     = 1
        TurnsToNextStop   = [Math]::Max(1, [int]$stops[1].TurnsFromPrevious)
        StationWindowTurn = 0
        Finished          = $false
    }
}

# Nach dem Spieler- UND Gegnerzug einmal ausfuehren. Der Halt wird erst in
# der NAECHSTEN Spielerrunde nutzbar (StationWindowTurn = Turn + 1).
# Die Gegenwart eines Bahnhofs wird nicht anhand von Texten ermittelt.
function Update-JourneyTurn($Game) {
    if ($null -eq $Game.Battle -or $null -eq $Game.Battle.Journey) { return '' }

    $journey = $Game.Battle.Journey
    $stops = @($Game.Route.JourneyStops)
    if ($journey.Finished) { return '' }

    # Die letzte Runde war ein Haltefenster: Fahrt fortsetzen.
    if ([int]$journey.StationWindowTurn -eq [int]$Game.Battle.Turn) {
        $journey.StationWindowTurn = 0
        if ([int]$journey.NextStopIndex -ge $stops.Count) {
            $journey.Finished = $true
            return ''
        }
        $journey.TurnsToNextStop = [Math]::Max(1,
            [int]$stops[[int]$journey.NextStopIndex].TurnsFromPrevious)
        return ''
    }

    if ([int]$journey.TurnsToNextStop -le 0) { return '' }
    $journey.TurnsToNextStop = [int]$journey.TurnsToNextStop - 1
    if ([int]$journey.TurnsToNextStop -gt 0) { return '' }

    $arrivedIndex = [int]$journey.NextStopIndex
    $journey.CurrentStopIndex = $arrivedIndex
    $journey.NextStopIndex = $arrivedIndex + 1
    $journey.StationWindowTurn = [int]$Game.Battle.Turn + 1
    if ($journey.NextStopIndex -ge $stops.Count) { $journey.Finished = $true }
    if ($Game.StationUnlocked -and $null -ne $Game.Battle.Performance) {
        $Game.Battle.Performance.StationOpportunities = [int]$Game.Battle.Performance.StationOpportunities + 1
    }

    return ((Get-GameText 'HaltEreignisse.BahnhofErreicht') + [string]$stops[$arrivedIndex].Name +
        (Get-GameText 'HaltEreignisse.BahnhofJokerNaechsteRunde'))
}
