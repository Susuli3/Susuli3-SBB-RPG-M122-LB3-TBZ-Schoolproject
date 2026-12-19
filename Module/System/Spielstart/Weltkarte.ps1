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
    $current = if ($stops.Count -ge 2) {
        (Get-GameText 'Weltkarte.LetzteFahrt') -f $stops[0].Name, $stops[-1].Name
    } else { Get-RouteSourceLabel $Game.Route }
    [pscustomobject]@{
        Regions = $regions; Open = $open; Level = $Game.Level
        Reputation = $Game.Reputation; Current = $current
    }
}

function Set-WorldMapJourney {
    param($Game, $Network, [string]$Start, [string]$Destination)
    if ($null -ne $Game.Battle) { throw (Get-GameText 'Weltkarte.Blockiert') }
    # Auch beim Übernehmen erneut prüfen. Die Auswahlansicht ist keine Spielregel.
    $access = Get-WorldMapAccess $Game
    $route = New-WorldMapJourney $Network $Start $Destination $access.Open
    $region = $Network.Stations[$Destination].Region
    $message = (Get-GameText 'Weltkarte.Gespeichert') -f $route.JourneyStops[0].Name, $route.JourneyStops[-1].Name
    # Eine Kopie hält die aktiven Daten bis zum erfolgreichen Speichern intakt.
    $candidate = $Game.PSObject.Copy()
    $candidate.Route = $route
    $candidate.Region = $region
    $candidate.StageIndex = 0
    $candidate.InRun = $false
    $candidate.Ending = ''
    $candidate.NextBattleBoss = $false
    Add-GameLog $candidate $message
    Save-Game $candidate
    foreach ($name in @('Route','Region','StageIndex','InRun','Ending','NextBattleBoss','EventLog')) {
        $Game.$name = $candidate.$name
    }
    return $message
}

function Show-WorldMapPlanner($Game) {
    try {
        if ($null -ne $Game.Battle) { throw (Get-GameText 'Weltkarte.Blockiert') }
        $network = Get-WorldMapNetwork
        $access = Get-WorldMapAccess $Game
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
        while ($true) {
            $origin = Read-WorldMapStation -Network $network -Access $access -Focus $origin
            if (-not $origin) { return }
            $plans = Get-WorldMapPlans $network $origin $access.Open
            if (-not $plans.Count) { throw (Get-GameText 'Weltkarte.Gesperrt') }
            if (-not $plans.ContainsKey($target)) {
                $target = $network.Stations[$origin].Neighbours.Keys |
                    Where-Object { $plans.ContainsKey($_) } | Select-Object -First 1
            }
            $selection = Read-WorldMapStation -Network $network -Access $access -Focus $target -Start $origin -Plans $plans
            if (-not $selection) { continue }
            $message = Set-WorldMapJourney $Game $network $origin $selection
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
