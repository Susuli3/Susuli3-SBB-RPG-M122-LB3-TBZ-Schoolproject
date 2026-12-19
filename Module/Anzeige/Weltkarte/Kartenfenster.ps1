#requires -Version 7.6
# Die Kopf- und Fusszeilen werden vor dem Relief reserviert. Lange Fahrten
# dürfen in der Vorschau auf zwei Zeilen umbrechen, ohne die Karte zu schieben.
function Get-WorldMapDetails {
    param($Network, $Access, [string]$Focus, [string]$Start, $Plan, [bool]$Confirm)
    $station = $Network.Stations[$Focus]
    $region = $Access.Regions[$station.Region]
    $stage = if ($Confirm) { 'Pruefen' } elseif ($Start) { 'Ziel' } else { 'Start' }
    $title = Get-GameText "Weltkarte.$stage"
    $details = ''
    if ($station.Region -notin $Access.Open) {
        $details = (Get-GameText 'Weltkarte.Voraussetzung') -f $region.MinimumLevel, $region.MinimumReputation, $region.RequiredBoss, $region.RequiredCategory
    }
    elseif (-not $Start) {
        $names = foreach ($id in $station.Neighbours.Keys) { $Network.Stations[$id].Name }
        $details = (Get-GameText 'Weltkarte.Anschluss') -f ($names -join ', ')
    }
    elseif ($Focus -eq $Start) { $details = Get-GameText 'Weltkarte.GleicherHalt' }
    elseif ($null -eq $Plan) { $details = Get-GameText 'Weltkarte.Gesperrt' }
    else {
        $names = foreach ($id in $Plan.Path) { $Network.Stations[$id].Name }
        $details = $names -join ' → '
    }
    $summary = if ($Plan) {
        (Get-GameText 'Weltkarte.Vorschau') -f $Plan.Turns, $Plan.Path.Count
    } else { (Get-GameText 'Weltkarte.Spielstand') -f $Access.Level, $Access.Reputation }
    [pscustomobject]@{
        Title = $title; Name = $station.Name; Region = $station.Region
        Text = $details; Summary = $summary
    }
}

# Spalten werden anhand der sichtbaren Zeichen bemessen. ANSI-Codes belegen keine Zelle.
function Format-WorldMapBar {
    param([string]$Left, [string]$Right, [int]$Width, [string]$Role)
    $gap = $Width - (Get-CuiTextWidth $Left) - (Get-CuiTextWidth $Right) - 4
    if ($gap -lt 1) { $Right = ''; $gap = 0 }
    Format-CuiPanelLine ('  ' + $Left + (' ' * $gap) + $Right + '  ') $Width $Role
}

function Format-WorldMapScreen {
    param($Canvas, $Access, [string]$Focus, [string]$Start, $Plan, [bool]$Confirm)
    $details = Get-WorldMapDetails $Canvas.Network $Access $Focus $Start $Plan $Confirm
    $width = $Canvas.Width
    $visible = $Canvas.View.Stations
    $count = @($visible.Values | Where-Object { $_.Region -in $Access.Open }).Count
    $status = (Get-GameText 'Weltkarte.Status') -f $count, $visible.Count
    $title = $Canvas.View.Title
    if ($title.Length -gt $width - 4) {
        $title = $title.Substring((Get-GameText 'Weltkarte.Titel').Length + 5)
    }
    $heading = Format-CuiAccent $title 'Titel'
    Format-WorldMapBar $heading $status $width 'NebenText'
    Format-WorldMapPixels $Canvas $Focus $Start $Plan

    $legend = @(
        (Format-CuiAccent (Get-GameText 'Weltkarte.Offen') 'Gesundheit')
        (Format-CuiAccent (Get-GameText 'Weltkarte.Zu') 'NebenText')
        (Format-CuiAccent (Get-GameText 'Weltkarte.Route') 'Warnung')
        (Format-CuiAccent (Get-GameText 'Weltkarte.Fokus') 'Auswahl')
    ) -join '   '
    Format-WorldMapBar $legend $details.Summary $width 'Text'

    $step = Format-CuiAccent ('▶ ' + $details.Title) 'Key'
    $station = $Canvas.Network.Stations[$Focus]
    $place = switch ($Canvas.View.Depth) {
        0 { $station.Canton }
        1 { $station.City }
        2 { $details.Region }
    }
    $destination = $details.Name
    if ($place -and $place -ne $details.Name -and ((Get-CuiTextWidth $step) + $destination.Length + $place.Length) -lt $width - 8) {
        $destination += '   /   ' + $place
    }
    Format-WorldMapBar $step $destination $width 'Text'
    # Im letzten Schritt muss der Hinweis zum Ersetzen immer sichtbar bleiben.
    if ($Confirm -and $details.Text.Length -gt $width - 4) {
        $details.Text = (Get-GameText 'Weltkarte.Zug') -f $Canvas.Network.Stations[$Start].Name, $details.Name
    }
    $info = @(Split-DisplayText $details.Text ($width - 4))
    Format-CuiPanelLine ('  ' + $info[0]) $width 'Text'
    $secondLine = if ($info.Count -gt 1) { $info[1] }
        elseif ($Confirm) { (Get-GameText 'Weltkarte.FahrtErsetzen') -f $details.Region }
        elseif ($Plan) {
            $next = $Canvas.Network.Stations[$Plan.Path[1]]
            (Get-GameText 'Weltkarte.ErsterHalt') -f $next.Name, $next.Neighbours[$Start]
        }
        elseif (-not $Start) { $Access.Current }
        else { '' }
    if ($secondLine.Length -gt $width - 4) { $secondLine = $secondLine.Substring(0, $width - 5) + '…' }
    Format-CuiPanelLine ('  ' + $secondLine) $width $(if ($Confirm) { 'Warnung' } else { 'NebenText' })

    $control = if ($Confirm) { Get-GameText 'Weltkarte.Bestaetigen' }
        elseif ($Canvas.View.Depth -eq 2) { Get-GameText 'Weltkarte.HaltWaehlen' }
        elseif ($width -ge 84) { Get-GameText 'Weltkarte.Bedienung' }
        else { Get-GameText 'Weltkarte.Kompakt' }
    Format-CuiPanelLine ('  ' + $control) $width 'Auswahl'
}

# Bei kleinen Fenstern, NO_COLOR und umgeleiteter Ausgabe bleiben dieselben
# Halte und dieselben Freischaltungen über eine kompakte Liste zugänglich.
function Format-WorldMapList {
    param($Network, $Access, [string]$Focus, [string]$Start, $Plan, [bool]$Confirm,
          [int]$Width, [int]$Height, [bool]$Keyboard, $View = $null)
    if ($null -eq $View) { $View = Get-WorldMapView $Network $Focus }
    $details = Get-WorldMapDetails $Network $Access $Focus $Start $Plan $Confirm
    $ids = @($View.Stations.Keys)
    $index = [array]::IndexOf($ids, $Focus)
    $title = $details.Title + '  ' + ($index + 1) + '/' + $ids.Count
    Format-CuiAccent $title 'Auswahl'
    $note = if ($Confirm) { (Get-GameText 'Weltkarte.FahrtErsetzen') -f $details.Region }
        elseif ($View.Depth -gt 0) { $View.Title.Substring((Get-GameText 'Weltkarte.Titel').Length + 5) }
        else { $details.Region }
    $display = @(
        Split-DisplayText $details.Text $Width
        Split-DisplayText $details.Summary $Width
        Split-DisplayText $note $Width
    )
    $control = if (-not $Keyboard) { '' }
        elseif ($Confirm) { Get-GameText 'Weltkarte.Kurz' }
        elseif ($View.Depth -eq 2) { Get-GameText 'Weltkarte.KurzWahl' }
        elseif ($Width -ge 32) { Get-GameText 'Weltkarte.Liste' }
        else { Get-GameText 'Weltkarte.KurzWahl' }
    $rows = if ($Keyboard) { [Math]::Clamp($Height - 3 - $display.Count, 1, $ids.Count) } else { $ids.Count }
    if ($Confirm) { $rows = 1 }
    $offset = [Math]::Clamp($index - [int][Math]::Floor($rows / 2), 0, $ids.Count - $rows)
    for ($i = $offset; $i -lt $offset + $rows; $i++) {
        $station = $Network.Stations[$ids[$i]]
        $marker = if ($station.Region -notin $Access.Open) { '×' } elseif ($station.Id -eq $Start) { '◆' } else { '●' }
        $prefix = if (-not $Keyboard) { '{0,2} ' -f ($i + 1) } elseif ($i -eq $index) { '▶ ' } else { '  ' }
        $tone = if ($i -eq $index) { 'Key' } else { 'Text' }
        Format-CuiAccent ($prefix + $marker + ' ' + $station.Name) $tone
    }
    if ($Keyboard -and $display.Count -gt $Height - $rows - 3) {
        # Extrem kleine Fenster zeigen die Endpunkte und die wichtigste Rückmeldung.
        if ($Confirm) {
            $display = @(
                (Get-GameText 'Weltkarte.Einsteigen') -f $Network.Stations[$Start].Name
                (Get-GameText 'Weltkarte.KurzZiel') -f $details.Name
                (Get-GameText 'Weltkarte.Uebernehmen')
            )
        } else { $display = @($display | Select-Object -First ($Height - $rows - 3)) }
    }
    $display
    if ($control) { Format-CuiAccent $control 'Auswahl' }
}

# Der Speicherstand ist die Quelle für Zugposition und Halte. Die Karte
# rekonstruiert keine Route, falls ein späterer Datenstand andere Gleise hat.
function Show-WorldMapProgress {
    param($Game, $Network, [string[]]$OpenRegions)
    $journey = $Game.Battle.Journey
    $stops = @($Game.Route.JourneyStops)
    $index = [int]$journey.CurrentStopIndex
    $name = $stops[$index].Name
    $position = (Get-GameText 'Weltkarte.Position') -f ($index + 1), $stops.Count
    $message = if ($journey.StationWindowTurn -eq $Game.Battle.Turn) {
        (Get-GameText 'Weltkarte.Ankunft') -f $name
    }
    elseif ($journey.Finished -or $journey.NextStopIndex -ge $stops.Count) {
        Get-GameText 'Weltkarte.Angekommen'
    }
    elseif ($journey.TurnsToNextStop -eq 1) {
        (Get-GameText 'Weltkarte.WeiterEinZug') -f $stops[$journey.NextStopIndex].Name
    }
    else {
        (Get-GameText 'Weltkarte.Weiter') -f $stops[$journey.NextStopIndex].Name, $journey.TurnsToNextStop
    }
    $byName = @{}
    foreach ($station in $Network.Stations.Values) { $byName[$station.Name] = $station.Id }
    $path = @(foreach ($stop in $stops) { $byName[$stop.Name] })
    $known = $path.Count -eq $stops.Count -and $null -notin $path
    for ($i = 1; $known -and $i -lt $path.Count; $i++) {
        $known = $Network.Stations[$path[$i - 1]].Neighbours.Contains($path[$i])
    }
    Clear-ScreenSafe
    $width = Get-DisplayWidth
    $height = Get-DisplayHeight
    if ($Network.Stations.Values.Detail -contains $true -and (Test-CuiAnsiSupport) -and $width -ge 52 -and $height -ge 18) {
        $anchor = $index
        while ($anchor -gt 0 -and -not $byName[$stops[$anchor].Name]) { $anchor-- }
        $point = if ($byName[$stops[$anchor].Name]) { $Network.Stations[$byName[$stops[$anchor].Name]] }
        $knownPath = @($path | Where-Object { $_ })
        Show-Section ('Fahrtverlauf · ' + $position)
        if ($point) {
            $rows = [Math]::Min(22, $height - 9)
            $miniPlan = @{ Path = $knownPath; Passed = $knownPath.IndexOf($point.Id) }
            $view = Get-WorldMapView $Network $point.Id 1
            $canvas = New-WorldMapCanvas $Network $OpenRegions ([Math]::Min(116,$width)) $rows $view
            foreach ($row in (Format-WorldMapPixels $canvas $point.Id '' $miniPlan)) {
                Show-CenteredLine $row
            }
            if ($anchor -ne $index) { Write-GameMessage ('Letzter Kartenpunkt · ' + $point.Name) }
        }
    }
    elseif ($known -and (Test-CuiAnsiSupport) -and $width -ge 70 -and $height -ge 21) {
        $rows = [Math]::Min(30, [Math]::Min($height - 7, [int][Math]::Floor($width / 4.2)))
        $mapWidth = [Math]::Min($width, [Math]::Min(148, 6 * $rows))
        $canvas = New-WorldMapCanvas $Network $OpenRegions $mapWidth $rows
        $plan = [pscustomobject]@{ Path = $path; Passed = $index }
        Show-CenteredLine (Format-WorldMapBar (Get-GameText 'Weltkarte.Standort') $position $mapWidth 'Auswahl')
        foreach ($row in (Format-WorldMapPixels $canvas $path[$index] '' $plan)) { Show-CenteredLine $row }
        Show-CenteredLine (Format-CuiAccent (Get-GameText 'Weltkarte.Fortschritt') 'NebenText')
    }
    else {
        Show-Section ((Get-GameText 'Weltkarte.Standort') + '   ' + $position)
        foreach ($line in (Split-DisplayText ($stops.Name -join ' → ') $width)) { Write-GameMessage $line }
    }
    Show-CenteredLine (Format-CuiAccent ((Get-GameText 'Weltkarte.Erreicht') -f $name) 'Auswahl')
    foreach ($line in (Split-DisplayText $message $width)) { Show-CenteredLine $line }
    Wait-GameConfirmation
}
