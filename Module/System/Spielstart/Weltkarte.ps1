#requires -Version 7.6
# Die Sitzungssteuerung verbindet Wirtschaft, Streckenmodell und Anzeige.
# Die Karte selbst benötigt weder einen API-Schlüssel noch Schreibrechte.
function Get-WorldMapAccess($Game) {
    $regions = @{}
    $open = @(foreach ($region in Get-RegionCatalog) {
        $regions[$region.Id] = $region
        if (Test-RegionAccess $Game $region.Id) { $region.Id }
    })
    $stops = @($Game.Route.JourneyStops)
    $current = if ($Game.CurrentStation) { 'Standort · ' + $Game.CurrentStation } elseif ($stops.Count -ge 2) {
        (Get-GameText 'Weltkarte.LetzteFahrt') -f $stops[0].Name, $stops[-1].Name
    } else { Get-RouteSourceLabel $Game.Route }
    [pscustomobject]@{
        Regions = $regions; Open = $open; Level = $Game.Level
        Reputation = $Game.Reputation; Current = $current
    }
}

function Resolve-WorldMapJourney($Game,$Network,[string]$Start,[string]$Destination,[bool]$Offline) {
    $access = Get-WorldMapAccess $Game
    $route = New-WorldMapJourney $Network $Start $Destination $access.Open
    if (-not $Offline) {
        try {
            $live = Get-TimetableJourney $Network.Stations[$Start].Name $Network.Stations[$Destination].Name
            # Ausschliesslich bekannte, freigegebene Endpunkte. Umstiege im
            # echten Fahrplan bleiben erhalten; die Karte ist schematisch.
            $route = $live
        }
        catch { Write-GameMessage 'Fahrplan nicht erreichbar · lokale Ersatzfahrt.' }
    }
    $route | Add-Member -NotePropertyName MapJourney -NotePropertyValue $true -Force
    $route
}
function Set-WorldMapJourney {
    param($Game, $Network, [string]$Start, [string]$Destination, $ConfirmedRoute = $null)
    if ($null -ne $Game.Battle) { throw (Get-GameText 'Weltkarte.Blockiert') }
    # Auch beim Übernehmen erneut prüfen. Die Auswahlansicht ist keine Spielregel.
    $access = Get-WorldMapAccess $Game
    $route = New-WorldMapJourney $Network $Start $Destination $access.Open
    if ($ConfirmedRoute) {
        if ($ConfirmedRoute.JourneyStops[0].Name -ne $Network.Stations[$Start].Name -or
            $ConfirmedRoute.JourneyStops[-1].Name -ne $Network.Stations[$Destination].Name) { throw 'Fahrt passt nicht zur Auswahl.' }
        $route = $ConfirmedRoute
    }
    $knownCurrent = @($Network.Stations.Values | Where-Object Name -eq $Game.CurrentStation)
    if ($knownCurrent.Count -and $knownCurrent[0].Id -ne $Start) { throw 'Die nächste Fahrt muss am aktuellen Standort beginnen.' }
    $route | Add-Member -NotePropertyName MapJourney -NotePropertyValue $true -Force
    $region = $Network.Stations[$Destination].Region
    $message = (Get-GameText 'Weltkarte.Gespeichert') -f $route.JourneyStops[0].Name, $route.JourneyStops[-1].Name
    # Eine Kopie hält die aktiven Daten bis zum erfolgreichen Speichern intakt.
    $candidate = $Game.PSObject.Copy()
    $candidate.Route = $route
    $candidate.CurrentStation = $route.JourneyStops[0].Name
    $candidate.RouteCompleted = $false
    $candidate.Region = $region
    $candidate.UnlockedRegions = @($Game.UnlockedRegions + $access.Open | Sort-Object -Unique)
    $candidate.StageIndex = 0
    $candidate.InRun = $false
    $candidate.Ending = ''
    $candidate.NextBattleBoss = $false
    Add-GameLog $candidate $message
    Save-Game $candidate
    foreach ($name in @('Route','CurrentStation','RouteCompleted','Region','UnlockedRegions','StageIndex','InRun','Ending','NextBattleBoss','EventLog')) {
        $Game.$name = $candidate.$name
    }
    return $message
}

function Show-WorldMapPlanner($Game, [switch]$Random, [switch]$Atlas) {
    try {
        if ($null -ne $Game.Battle) { throw (Get-GameText 'Weltkarte.Blockiert') }
        if (-not $Random -and -not $PSBoundParameters.ContainsKey('Atlas')) {
            $mode = if ($script:Prefs.Map -eq 'Zuletzt benutzt') { $script:Prefs.LastMap } else { $script:Prefs.Map }
            $Atlas = $mode -eq 'Kantonsatlas'
        }
        $network = Get-WorldMapNetwork -Atlas:$Atlas
        # Bei einem lokalen Bahnhof darf der Wechsel zur Übersicht den Zug
        # nicht unbemerkt versetzen. Auch Zufallsfahrten beginnen am Standort.
        if (-not $Atlas -and $Game.CurrentStation -and $Game.CurrentStation -notin $network.Stations.Values.Name) {
            $network = Get-WorldMapNetwork -Atlas
            $Atlas = $true
        }
        $access = Get-WorldMapAccess $Game
        if (-not $Random) {
            $script:Prefs.LastMap = if ($Atlas) { 'Kantonsatlas' } else { 'Übersicht' }
            Save-JrpgPreferences
        }
        $current = @($Game.Route.JourneyStops)
        $origin = 'ZH'
        $target = ''
        if ($current.Count -ge 2) {
            foreach ($station in $network.Stations.Values) {
                if ($station.Region -notin $access.Open) { continue }
                if ($station.Name -eq $current[0].Name) { $origin = $station.Id }
                if ($station.Name -eq $current[-1].Name) { $target = $station.Id }
            }
        }
        $location = @($network.Stations.Values | Where-Object Name -eq $Game.CurrentStation)
        if ($location.Count) { $origin = $location[0].Id }
        while ($true) {
            if (-not $location.Count -and -not $Random) {
                $origin = if ($Atlas) { Read-AtlasStation $network $access $origin }
                    else { Read-WorldMapStation -Network $network -Access $access -Focus $origin }
                if (-not $origin) { return }
            }
            $plans = Get-WorldMapPlans $network $origin $access.Open
            if (-not $plans.Count) { throw (Get-GameText 'Weltkarte.Gesperrt') }
            if (-not $plans.ContainsKey($target)) {
                $target = $network.Stations[$origin].Neighbours.Keys |
                    Where-Object { $plans.ContainsKey($_) } | Select-Object -First 1
            }
            $selection = if ($Random) { @($plans.Keys) | Get-Random }
                elseif ($Atlas) { Read-AtlasStation $network $access $target $origin $plans }
                else { Read-WorldMapStation -Network $network -Access $access -Focus $target -Start $origin -Plans $plans -PickOnly }
            if (-not $selection) { if ($location.Count) { return }; continue }
            Clear-ScreenSafe
            Show-Section 'FAHRPLAN · Verbindung prüfen'
            $confirmed = Resolve-WorldMapJourney $Game $network $origin $selection ([bool]$script:OfflineMode)
            $confirmed = Add-ConfiguredFormation $confirmed
            Show-JourneyStopList $confirmed
            Write-GameMessage ('Quelle · ' + (Get-RouteSourceLabel $confirmed))
            Write-GameMessage ('Fahrtdauer · ' + (Get-RouteDuration $confirmed) + ' Spielrunden gemäss Fahrplan')
            if (-not (Read-SafeConfirmation 'Diese Fahrt und Zielregion übernehmen?')) { if ($Random) { return }; continue }
            $message = Set-WorldMapJourney $Game $network $origin $selection $confirmed
            Show-DepartureScene $Game.Player
            Clear-ScreenSafe
            Show-Section (Get-GameText 'Weltkarte.Titel')
            Write-GameMessage $message
            Wait-GameConfirmation
            return
        }
    }
    catch {
        Clear-ScreenSafe
        Write-GameMessage (Get-GameText 'Weltkarte.Fehler')
        Write-GameMessage $_.Exception.Message
        Wait-GameConfirmation
    }
}


function Show-LocalTimetable($Game, $Files) {
    try {
        if ($Game.Battle) { throw (Get-GameText 'Weltkarte.Blockiert') }
        $options = [ordered]@{}
        for ($i = 0; $i -lt $Files.Count; $i++) { $options[[string]($i + 1)] = $Files[$i].BaseName }
        $options['0'] = 'Zurück'
        Clear-ScreenSafe
        $key = Read-MenuSelection $options 'Lokale Fahrpläne · railML 2.x'
        $index = ConvertTo-SelectionIndex $key $Files.Count
        if ($index -lt 0) { return }
        $network = Get-WorldMapNetwork -Atlas
        $access = Get-WorldMapAccess $Game
        $trip = Import-JrpgTimetable $Files[$index].FullName $network $access.Open
        $first = $network.Stations[$trip.Start].Name
        if ($Game.CurrentStation -and $Game.CurrentStation -ne $first) {
            throw "Die importierte Fahrt beginnt in $first. Dein Standort ist $($Game.CurrentStation)."
        }
        Clear-ScreenSafe
        Show-Section ('LOKAL · ' + $Files[$index].BaseName)
        Show-JourneyStopList $trip.Route
        Write-GameMessage ('Fahrtdauer · ' + (Get-RouteDuration $trip.Route) + ' Spielrunden')
        if (-not (Read-SafeConfirmation 'Aktuelle Fahrt durch den lokalen Fahrplan ersetzen?')) { return }
        $message = Set-WorldMapJourney $Game $network $trip.Start $trip.Destination $trip.Route
        Show-DepartureScene $Game.Player
        Write-GameMessage $message
    }
    catch { Write-GameMessage $_.Exception.Message }
    Wait-GameConfirmation
}
