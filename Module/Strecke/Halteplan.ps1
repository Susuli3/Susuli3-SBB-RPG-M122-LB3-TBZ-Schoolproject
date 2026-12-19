#requires -Version 7.6
<#
Halteplan.ps1 - Gespeicherte Bahnhofhalte und Spielzug-Abstaende

Die Live-Daten werden einmal zu einem Halteplan umgerechnet. Danach sind
keine Echtzeit-Abfragen mehr erforderlich. Ein Kampf ist nicht an die
aktuelle Uhrzeit gebunden: Minuten werden in ganze Spielzuege umgerechnet.
#>

# Ein Halt ist eine Datenkopie; nicht das veraenderliche API-Objekt.
function New-JourneyStop(
    [string]$Name,
    [string]$Arrival,
    [string]$Departure,
    [int]$TurnsFromPrevious = 0
) {
    return [pscustomobject]@{
        Name              = $Name
        Arrival           = $Arrival
        Departure         = $Departure
        TurnsFromPrevious = $TurnsFromPrevious
    }
}

# Erkennt das API-Zeitformat (auch +0200) und gibt einen Zeitpunkt zurueck.
# Fehlende Angaben bleiben $null und werden spaeter konservativ behandelt.
function Convert-StopTime([string]$Value) {
    if ([string]::IsNullOrWhiteSpace($Value)) { return $null }

    # Die Transport-API liefert teils +0200 statt +02:00.
    $normalized = [regex]::Replace($Value, '([+-]\d{2})(\d{2})$', '$1:$2')
    $parsed = [datetimeoffset]::MinValue
    if ([datetimeoffset]::TryParse($normalized, [ref]$parsed)) {
        return $parsed
    }
    return $null
}

# Etwa vier Fahrplanminuten entsprechen einem Spielzug; pro Halt mindestens
# ein und hoechstens acht Zuege. Bei fehlenden Zeiten gelten drei Zuege.
# Diese Skalierung ist GAMEPLAY und kein Echtzeit-Taktgeber.
function Get-StopTurnInterval([string]$PreviousDeparture, [string]$NextArrival) {
    $fromTime = Convert-StopTime $PreviousDeparture
    $toTime = Convert-StopTime $NextArrival

    if ($null -eq $fromTime -or $null -eq $toTime) { return 3 }
    $minutes = ($toTime - $fromTime).TotalMinutes
    if ($minutes -le 0) { return 3 }

    return [int][Math]::Max(1, [Math]::Min(8, [Math]::Ceiling($minutes / 4.0)))
}

# Summiert dieselben API-Zugintervalle, die der Kampf-Countdown verwendet.
function Get-RouteDuration($Route) {
    $stops = @($Route.JourneyStops)
    if ($stops.Count -lt 2) { return 0 }
    $intervals = [int](($stops | Measure-Object TurnsFromPrevious -Sum).Sum)
    return $intervals + [Math]::Max(0,$stops.Count - 2)
}

# Ein durchgehender Kampf entlang einer Fahrplan-Snapshot-Route.
# Die bisherigen drei Etappen des klassischen Offline-Tests bleiben getrennt.
function New-JourneyRoute(
    [string]$Source,
    [string]$Category,
    [object[]]$Stops,
    [int]$Delay,
    [int]$Occupancy,
    [bool]$Construction = $false
) {
    if ($null -eq $Stops -or $Stops.Count -lt 2) {
        throw (Get-GameText 'Halteplan.EineFahrtBenotigtMindestensStartUndZiel')
    }

    $departure = [string]$Stops[0].Name
    $destination = [string]$Stops[$Stops.Count - 1].Name
    return [pscustomobject]@{
        Source          = $Source
        Category        = $Category
        Formation       = @()
        FormationSource = 'SIMULIERT'
        JourneyStops    = @($Stops)
        SnapshotTakenAt = (Get-Date).ToString('o')
        OperationDate   = ''
        # Die drei bisherigen Kampfbedingungen werden weiter angewendet.
        Stages          = @((New-Stage ('Fahrt: ' + $departure + ' - ' + $destination) $false $Delay $Occupancy $Construction))
    }
}

# Offline-Snapshot zum Spielen ohne API. Nicht identisch mit der klassischen,
# absichtlich dreiteiligen Offline-Teststrecke (Get-OfflineRoute).
function New-OfflineJourneyRoute {
    $oldRoute = Get-OfflineRoute
    $originalStages = @($oldRoute.Stages)

    $start = [string]$originalStages[0].Name -replace ' \(Bahnhof\)$', ''
    $end = [string]$originalStages[$originalStages.Count - 1].Name -replace ' \(Bahnhof\)$', ''
    $turnsToDestination = [Math]::Max(1, [int]$script:OfflineTrackDefinition.SnapshotTurnsToDestination)
    $stops = @(
        (New-JourneyStop $start '' '' 0)
        (New-JourneyStop $end '' '' $turnsToDestination)
    )

    # Die Baustelle und die Verspaetung des Beispiels bleiben als
    # Kampfbedingungen erhalten, obwohl jetzt eine Fahrt statt drei
    # aufeinanderfolgenden Kaempfen stattfindet.
    $middleStage = $originalStages[1]
    $route = New-JourneyRoute $oldRoute.Source $oldRoute.Category $stops `
        ([int]$middleStage.Delay) `
        ([int]$middleStage.Occupancy) `
        ([bool]$middleStage.Construction)
    $route.Formation = @($oldRoute.Formation)
    $route.FormationSource = [string]$oldRoute.FormationSource
    return $route
}
