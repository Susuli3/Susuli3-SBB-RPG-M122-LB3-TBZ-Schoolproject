#requires -Version 7.6
# Verwendet den normalen Weg von den XML-Daten bis zum gespeicherten Kampf.
function Run-WorldMapTests {
    Show-Subsection 'WELTKARTE / NETZ / FAHRTVERLAUF'
    . (Join-Path $PSScriptRoot '../Module/System/Spielstart/Weltkarte.ps1')
    $network = Get-WorldMapNetwork
    $game = New-Game (New-OfflineJourneyRoute)
    Assert-True ($game.Player.Money -eq 0 -and $game.Player.Wagons.Count -eq 3) 'Neues Spiel CHF 0 mit vollständigem Startzug'
    $gate = New-Game (New-OfflineJourneyRoute)
    $gate.Player.Money = 9999
    Assert-True (-not (Invoke-ShopPurchase $gate '7').Success) 'Geld allein schaltet keine Evolution frei'
    $gate.Level = 3
    $gate.Reputation = 8
    $gate.VisitedStations = @('Bern','Olten','Basel SBB')
    $gate.Economy.DefeatedBossRegions = @('Mittelland')
    Assert-True ((Invoke-ShopPurchase $gate '7').Success -and $gate.Player.Category -eq 'RE' -and $gate.Player.Money -eq 9749) 'RE benötigt alle fünf Bedingungen'
    Assert-True (-not (Invoke-ShopPurchase $gate '7').Success) 'IR benötigt den nächsten Boss und Ziele'
    $access = Get-WorldMapAccess $game
    $plans = Get-WorldMapPlans $network 'ZH' $access.Open
    $regions = @(Get-RegionCatalog).Id
    Assert-True ($network.Stations.Count -eq 15 -and $network.Edges.Count -eq 19) 'Schweiz mit 15 Bahnhöfen und 19 Gleisen'
    Assert-True ($plans.Count -eq 7 -and -not $plans.ContainsKey('BR') -and -not $plans.ContainsKey('ZH')) 'Startnetz ohne gesperrte oder identische Ziele'
    Assert-True (($plans.GE.Path -join '-') -eq 'ZH-OL-BE-LS-GE' -and $plans.GE.Turns -gt 6) 'Reisezeit enthält auch drei Zwischenhalte'
    # Die Quelldatei bleibt unverändert. Jede defekte Kopie muss vor dem
    # ersten Planungsschritt zurückgewiesen werden.
    $source = Get-Content -Raw -Encoding utf8 -LiteralPath (Join-Path $PSScriptRoot '../Module/Strecke/Daten/Schweiz.xml')
    $invalid = @(
        $source.Replace('nach="OL"', 'nach="XX"')
        $source.Replace('zuege="3"', 'zuege="0"')
        $source.Replace('x="69"', 'x="0"')
        $source.Replace('<Schweiz>', '<!DOCTYPE Schweiz><Schweiz>')
    )
    $tempPath = [System.IO.Path]::GetTempFileName()
    try {
        foreach ($xml in $invalid) {
            [System.IO.File]::WriteAllText($tempPath, $xml)
            $rejected = $false
            try { [void](Get-WorldMapNetwork -Path $tempPath) } catch { $rejected = $true }
            if (-not $rejected) { throw 'Ungültiges Testnetz wurde akzeptiert.' }
        }
    }
    finally { [System.IO.File]::Delete($tempPath) }
    Assert-True $rejected 'Unbekanntes Ziel, ungültige Fahrzeit, Randposition und DTD abgewiesen'

    $allPairs = 0
    foreach ($startId in $network.Stations.Keys) {
        $all = Get-WorldMapPlans $network $startId $regions
        foreach ($destination in $all.Keys) {
            $path = $all[$destination].Path
            if ($path[0] -ne $startId -or $path[-1] -ne $destination) { throw 'Falsche Endpunkte' }
            $turns = $path.Count - 2
            for ($i = 1; $i -lt $path.Count; $i++) {
                $neighbours = $network.Stations[$path[$i - 1]].Neighbours
                if (-not $neighbours.Contains($path[$i])) { throw 'Fehlendes Gleis' }
                $turns += $neighbours[$path[$i]]
            }
            if ($turns -ne $all[$destination].Turns) { throw 'Falsche Reisedauer' }
            $allPairs++
        }
    }
    Assert-True ($allPairs -eq 210) 'Alle 210 gerichteten Bahnhofspaare erreichbar'
    $prior = $game | ConvertTo-Json -Depth 24
    $rejected = $false
    try { [void](Set-WorldMapJourney $game $network 'ZH' 'CH') } catch { $rejected = $true }
    Assert-True ($rejected -and ($game | ConvertTo-Json -Depth 24) -ceq $prior) 'Gesperrtes Ziel lässt den Spielstand unverändert'

    $game.Level = 6
    $game.Reputation = 25
    Assert-True (-not (Test-RegionAccess $game 'Alpenraum')) 'Regionalboss bleibt Voraussetzung'
    $game.Economy.DefeatedBossRegions = @('Mittelland')
    $game.Player.Category = 'RE'
    Assert-True ((Test-RegionAccess $game 'Alpenraum') -and -not (Test-RegionAccess $game 'Ostschweiz')) 'Alpen erreichbar, Ostschweiz noch gesperrt'
    $game.Economy.DefeatedBossRegions += 'Alpenraum'
    $game.Player.Category = 'IR'
    Assert-True ((Test-RegionAccess $game 'Ostschweiz') -and (Get-WorldMapAccess $game).Open.Count -eq 3) 'Nach dem zweiten Regionalboss sind alle Regionen offen'
    [void](Set-WorldMapJourney $game $network 'ZH' 'LG')
    $loaded = Load-Game
    Assert-True ($loaded.Region -eq 'Alpenraum' -and $loaded.Route.JourneyStops[-1].Name -eq 'Lugano' -and
        $loaded.Route.Source -eq 'OFFLINE / WELTKARTE' -and $loaded.StageIndex -eq 0) 'Kartenfahrt und Zielregion gemeinsam gespeichert'

    [void](Set-WorldMapJourney $game $network 'ZH' 'GE')
    $game.InRun = $true
    Start-Battle $game
    $loaded = Load-Game
    $blocked = $false
    try { [void](Set-WorldMapJourney $loaded $network 'OL' 'BS') } catch { $blocked = $true }
    Assert-True ($blocked -and $loaded.Battle.Journey.TurnsToNextStop -ge 1) 'Keine Umplanung im Kampf, Restzüge nach Laden korrekt'
    Assert-True ($loaded.Route.JourneyStops.Count -gt 2) 'API-/Kartenreise behält mehrere Halte über die Kämpfe hinweg'
    $elapsed = 0
    while ($loaded.Battle.Journey.CurrentStopIndex -lt 4 -and $elapsed -lt 25) {
        [void](Update-JourneyTurn $loaded)
        $loaded.Battle.Turn++
        $elapsed++
    }
    Assert-True ($elapsed -eq $plans.GE.Turns) 'Vorschau stimmt mit dem echten Halte-Countdown überein'

    $displayModule = Get-Module Anzeige | Select-Object -First 1
    $geometry = & $displayModule {
        param($Network, $Access, $Plans)
        $seen = @{}
        $focus = 'ZH'
        for ($i = 0; $i -lt $Network.Stations.Count; $i++) {
            $seen[$focus] = $true
            $focus = Get-NextWorldMapStation $Network $focus 'Tab'
        }
        $valid = $seen.Count -eq 15 -and $focus -eq 'ZH'
        foreach ($width in @(70,73,96,122,148)) {
            $canvas = New-WorldMapCanvas $Network $Access.Open $width 14
            $lines = @(Format-WorldMapScreen $canvas $Access 'GE' 'ZH' $Plans.GE $true)
            if ($lines.Count -ne 20 -or $canvas.Labels.Count -ne 15) { $valid = $false }
            foreach ($line in $lines) {
                if ((Get-CuiTextWidth $line) -ne $width) { $valid = $false }
            }
        }
        $small = @(Format-WorldMapList $Network $Access 'GE' 'ZH' $Plans.GE $true 24 8 $true)
        return ($valid -and $small.Count -lt 8 -and
            @($small | Where-Object { (Get-CuiTextWidth $_) -gt 24 }).Count -eq 0)
    } $network $access $plans
    Assert-True $geometry 'Tab erreicht alle Bahnhöfe, Karten- und Listenansicht bleiben im Fenster'
}
