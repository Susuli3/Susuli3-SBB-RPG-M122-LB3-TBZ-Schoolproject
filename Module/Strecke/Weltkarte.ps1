#requires -Version 7.6
# Ein lokaler Spielplan mit zwei Richtungen pro Gleis. Es wird weder eine
# API abgefragt noch eine XML-Anweisung als PowerShell ausgeführt.
function Get-WorldMapNetwork {
    param([string]$Path = (Join-Path $PSScriptRoot 'Daten/Schweiz.xml'), [switch]$Atlas)

    # Ein Lesefehler darf kein teilweise geladenes Netz zurückgeben.
    $ErrorActionPreference = 'Stop'
    $settings = [System.Xml.XmlReaderSettings]::new()
    $settings.DtdProcessing = [System.Xml.DtdProcessing]::Prohibit
    $settings.XmlResolver = $null
    $settings.ValidationType = [System.Xml.ValidationType]::Schema
    $settings.Schemas.XmlResolver = $null
    [void]$settings.Schemas.Add($null, (Join-Path $PSScriptRoot 'Daten/Schweiz.xsd'))
    $reader = [System.Xml.XmlReader]::Create($Path, $settings)
    try {
        $document = [System.Xml.XmlDocument]::new()
        $document.XmlResolver = $null
        $document.Load($reader)
    }
    finally { $reader.Dispose() }

    # Die Reihenfolge der Datei bestimmt auch die Reihenfolge der Tab-Taste.
    $stations = [ordered]@{}
    $names = @{}
    $coordinates = @{}
    foreach ($node in $document.SelectNodes('/Schweiz/Bahnhoefe/Halt')) {
        if (-not $Atlas -and $node.detail -eq 'true') { continue }
        $name = $node.GetAttribute('name')
        # Die Gleiskontur braucht auch bei der kleinsten Darstellung einen Rand.
        $position = '{0},{1}' -f [int]$node.x, [int]$node.y
        if ($names[$name] -or $coordinates[$position]) {
            throw "Bahnhofsname oder Position mehrfach vergeben: $name"
        }
        $names[$name] = $true
        $coordinates[$position] = $true
        if ($name -notmatch '^[\p{L}][\p{L} ./-]{0,25}$' -or
            [int]$node.x -lt 2 -or [int]$node.x -gt 117 -or
            [int]$node.y -lt 2 -or [int]$node.y -gt 45) {
            throw "Ungültiger Bahnhof oder Position ausserhalb des Reliefs: $name"
        }
        $stations[$node.id] = [pscustomobject]@{
            Id = $node.id
            Name = $name
            X = [int]$node.x
            Y = [int]$node.y
            Label = $node.label
            Region = $node.region
            Canton = $node.kanton
            City = $node.stadt
            Detail = ($node.detail -eq 'true')
            Neighbours = [ordered]@{}
        }
    }

    $edges = foreach ($edge in $document.SelectNodes('/Schweiz/Strecken/Gleis')) {
        $a = $stations[$edge.von]
        $b = $stations[$edge.nach]
        if (-not $a -or -not $b) { continue }
        if ($a.Id -eq $b.Id -or $a.Neighbours.Contains($b.Id)) {
            throw "Ungültige oder doppelte Verbindung: $($a.Name) – $($b.Name)"
        }
        $a.Neighbours[$b.Id] = [Math]::Max(1,[int]$edge.zuege)
        $b.Neighbours[$a.Id] = [Math]::Max(1,[int]$edge.zuege)
        [pscustomobject]@{ From = $a.Id; To = $b.Id }
    }
    [pscustomobject]@{ Stations = $stations; Edges = @($edges) }
}

# Dijkstra berechnet alle erreichbaren Ziele in einem Durchgang. Die Kosten
# sind Spielzüge. Luftlinie und Fahrplanminuten spielen hier keine Rolle.
function Get-WorldMapPlans {
    param($Network, [string]$Start, [string[]]$OpenRegions)

    $stations = $Network.Stations
    $plans = @{}
    if (-not $stations.Contains($Start) -or $stations[$Start].Region -notin $OpenRegions) {
        return $plans
    }
    $cost = @{ $Start = 0 }
    $previous = @{}
    $visited = @{}
    while ($true) {
        $nearest = $null
        $best = [int]::MaxValue
        foreach ($id in $stations.Keys) {
            if (-not $visited[$id] -and $cost.ContainsKey($id) -and $cost[$id] -lt $best) {
                $nearest = $id
                $best = $cost[$id]
            }
        }
        if ($null -eq $nearest) { break }
        $visited[$nearest] = $true
        $neighbours = $stations[$nearest].Neighbours
        foreach ($next in $neighbours.Keys) {
            if ($visited[$next] -or $stations[$next].Region -notin $OpenRegions) { continue }
            # Update-JourneyTurn verbraucht nach der Ankunft genau eine
            # Halterunde vor der Weiterfahrt. Am Ziel gibt es keine Weiterfahrt.
            $departureTurn = if ($nearest -eq $Start) { 0 } else { 1 }
            $candidate = $best + $departureTurn + $neighbours[$next]
            if (-not $cost.ContainsKey($next) -or $candidate -lt $cost[$next]) {
                $cost[$next] = $candidate
                $previous[$next] = $nearest
            }
        }
    }
    foreach ($id in $cost.Keys) {
        if ($id -eq $Start) { continue }
        $path = @($id)
        while ($path[0] -ne $Start) {
            $path = @($previous[$path[0]]) + $path
        }
        $plans[$id] = [pscustomobject]@{ Path = $path; Turns = $cost[$id] }
    }
    return $plans
}

# Nur die Halte kommen in den Spielstand. Selbst nach einer Änderung am
# XML-Netz bleiben gespeicherte Kämpfe und Ankunftsfenster reproduzierbar.
function New-WorldMapJourney {
    param($Network, [string]$Start, [string]$Destination, [string[]]$OpenRegions)

    $plans = Get-WorldMapPlans $Network $Start $OpenRegions
    if (-not $plans.ContainsKey($Destination)) { throw (Get-GameText 'Weltkarte.Gesperrt') }
    $previousStation = $null
    $stops = foreach ($id in $plans[$Destination].Path) {
        $station = $Network.Stations[$id]
        $turns = if ($null -eq $previousStation) { 0 } else { $previousStation.Neighbours[$id] }
        New-JourneyStop $station.Name '' '' $turns
        $previousStation = $station
    }
    # Das Ersatzangebot orientiert sich an der Zielregion. Live-Fahrten
    # behalten die echte Zugkategorie aus der API.
    $category = switch ($Network.Stations[$Destination].Region) {
        'Alpenraum' { 'IR' }; 'Ostschweiz' { 'IC' }; default { 'S' }
    }
    New-JourneyRoute 'OFFLINE / WELTKARTE' $category $stops 0 2 $false
}
