#requires -Version 7.6
# Das Relief und die Strecken werden auf einem gemeinsamen Raster aus
# Halbpixeln gezeichnet. Nur die letzte Stufe erzeugt ANSI-Steuerfolgen.
function Get-WorldMapArt {
    if ($null -eq $script:WorldMapArt) {
        $directory = Join-Path $PSScriptRoot '../../../Assets/Karten'
        $palette = Import-JrpgStaticData (Join-Path $directory 'Palette.json')
        $terrain = if ($script:Prefs.Terrain -eq 'Einfach') {
            @('.' * 120) * 48
        } elseif (($env:SBB_JRPG_CLASSIC_PIXELS -eq '1' -or $script:Prefs.Pixels -eq 'Klassisch')) {
            Get-Content -LiteralPath (Join-Path $directory 'Schweiz.txt') -Encoding utf8
        } else { Import-JrpgTerrain (Join-Path $directory 'Schweiz.tmx') }
        if ($terrain.Count -ne 48 -or @($terrain | Where-Object Length -ne 120).Count) {
            throw 'Schweiz.tmx muss 120 × 48 Pixel enthalten.'
        }
        # Separate, typisierte Schlüssel für Vorder- und Hintergrundfarben.
        $fg = [hashtable]::new([StringComparer]::Ordinal)
        $bg = [hashtable]::new([StringComparer]::Ordinal)
        foreach ($key in $palette.Keys) {
            $rgb = [Convert]::ToInt32($palette[$key].Substring(1),16)
            $fg[$key] = $PSStyle.Foreground.FromRgb($rgb)
            $bg[$key] = $PSStyle.Background.FromRgb($rgb)
        }
        foreach ($symbol in ($terrain -join '').ToCharArray()) {
            if (-not $palette.Contains([string]$symbol)) { throw "Unbekannte Kartenfarbe: $symbol" }
        }
        $script:WorldMapArt = [pscustomobject]@{ Terrain = $terrain; Foreground = $fg; Background = $bg }
    }
    return $script:WorldMapArt
}

# Ansichtsgrösse und Netz bleiben beim Navigieren meist konstant. Die
# aufwendigeren Schritte müssen nur bei einer Grössenänderung erneut laufen.
function New-WorldMapCanvas {
    param($Network, [string[]]$OpenRegions, [int]$Width, [int]$Rows, $View = $null)
    if ($null -eq $View) { $View = Get-WorldMapView $Network '' }
    $art = Get-WorldMapArt
    $height = 2 * $Rows
    $pixels = [string[]]::new($Width * $height)
    $points = @{}
    for ($y = 0; $y -lt $height; $y++) {
        $source = $art.Terrain[[int][Math]::Round($View.Top + $View.SpanY * $y / ($height - 1))]
        for ($x = 0; $x -lt $Width; $x++) {
            $pixels[$y * $Width + $x] = [string]$source[[int][Math]::Round($View.Left + $View.SpanX * $x / ($Width - 1))]
        }
    }
    if ($View.Depth -eq 0) { Set-JrpgFlag $pixels $Width $Rows }
    # Bei kleiner Auflösung können eng benachbarte Halte auf dieselbe Zelle
    # fallen. Zuerst die Hauptbahnhöfe platzieren, dann freie Nachbarzellen.
    $occupied = @{}
    $ordered = @($Network.Stations.Values | Sort-Object Detail -Stable)
    foreach ($station in $ordered) {
        $x = [int][Math]::Round(($station.X - $View.Left) * ($Width - 1) / $View.SpanX)
        $y = [int][Math]::Round(($station.Y - $View.Top) * ($Rows - 1) / $View.SpanY)
        $pos = $y * $Width + $x
        $inside = $x -ge 0 -and $x -lt $Width -and $y -ge 0 -and $y -lt $Rows
        if ($inside -and $occupied[$pos]) {
            for ($radius = 1; $occupied[$pos] -and $radius -lt $Width; $radius++) {
                foreach ($dx in @($radius, -$radius)) {
                    if ($x + $dx -lt 1 -or $x + $dx -ge $Width - 1) { continue }
                    if (-not $occupied[$pos + $dx]) { $x += $dx; $pos += $dx; break }
                }
            }
        }
        if ($inside) { $occupied[$pos] = $true }
        $points[$station.Id] = [pscustomobject]@{
            Inside = $inside
            X = $x
            Y = $y
            Open = $station.Region -in $OpenRegions
        }
    }

    # Pro Verbindung die Indizes einmal ablegen. Die Routenvorschau kann
    # dadurch auch die Gegenrichtung ohne zweite Geometrie hervorheben.
    $tracks = @{}
    foreach ($edge in $Network.Edges) {
        $a = $points[$edge.From]
        $b = $points[$edge.To]
        $dx = $b.X - $a.X
        $dy = 2 * ($b.Y - $a.Y)
        $steps = [Math]::Max([Math]::Abs($dx),[Math]::Abs($dy))
        # Gleise ausserhalb des Ausschnitts dürfen bis zum Bildrand reichen.
        # Auch bei zwei unsichtbaren Endpunkten kann die Linie das Bild kreuzen.
        if ($steps -eq 0) { continue }
        $indices = @(for ($step = 0; $step -le $steps; $step++) {
            $x = $a.X + [int][Math]::Round($dx * $step / $steps)
            $y = 2 * $a.Y + [int][Math]::Round($dy * $step / $steps)
            if ($x -lt 1 -or $x -ge $Width - 1 -or $y -lt 1 -or $y -ge $height - 1) { continue }
            $pos = $y * $Width + $x
            $pixels[$pos - 1] = 'ink'
            $pixels[$pos + 1] = 'ink'
            $pixels[$pos - $Width] = 'ink'
            $pixels[$pos + $Width] = 'ink'
            $pos
        })
        $tracks["$($edge.From)-$($edge.To)"] = $indices
        $tracks["$($edge.To)-$($edge.From)"] = $indices
    }
    foreach ($edge in $Network.Edges) {
        $role = if ($points[$edge.From].Open -and $points[$edge.To].Open) { 'track' } else { 'closed' }
        foreach ($index in $tracks["$($edge.From)-$($edge.To)"]) { $pixels[$index] = $role }
    }

    # Ein Textschild darf weder einen Bahnhof noch ein anderes Schild überdecken.
    # Bei mehreren freien Positionen gewinnt die mit den wenigsten verdeckten Gleispixeln.
    $reserved = [bool[]]::new($Width * $Rows)
    foreach ($point in $points.Values) {
        if (-not $point.Inside) { continue }
        $reserved[$point.Y * $Width + $point.X] = $true
    }
    $labels = @{}
    foreach ($station in $ordered) {
        $point = $points[$station.Id]
        if (-not $point.Inside -or -not $View.Stations.Contains($station.Id)) { continue }
        $size = $station.Name.Length + 3
        $left = [Math]::Clamp($point.X - [int][Math]::Floor($size / 2), 0, ($Width - $size))
        $side = if ($station.Label -eq 'oben') { -1 } else { 1 }
        $best = [int]::MaxValue
        $position = -1
        $options = @(
            ,@($left, ($point.Y + $side), 0)
            ,@($left, ($point.Y - $side), 1)
            ,@(($point.X + 1), $point.Y, 2)
            ,@(($point.X - $size), $point.Y, 2)
        )
        foreach ($option in $options) {
            $x, $y, $score = $option
            if ($x -lt 0 -or $x + $size -gt $Width -or $y -lt 0 -or $y -ge $Rows) { continue }
            for ($i = $x; $i -lt $x + $size; $i++) {
                if ($reserved[$y * $Width + $i]) { $score = [int]::MaxValue; break }
                $upper = $y * 2 * $Width + $i
                if ($pixels[$upper] -in @('track','closed')) { $score += 4 }
                if ($pixels[$upper + $Width] -in @('track','closed')) { $score += 4 }
            }
            if ($score -lt $best) { $position = $y * $Width + $x; $best = $score }
        }
        # Bei Platzmangel bleibt der Punkt sichtbar. Die Fusszeile nennt den Fokus.
        if ($position -lt 0) { continue }
        $labels[$station.Id] = $position
        for ($offset = 0; $offset -lt $size; $offset++) { $reserved[$position + $offset] = $true }
    }
    return [pscustomobject]@{
        Width = $Width; Rows = $Rows; Art = $art; Pixels = $pixels
        Points = $points; Tracks = $tracks; Labels = $labels; Network = $Network; View = $View
    }
}

function Format-WorldMapPixels {
    param($Canvas, [string]$Focus, [string]$Start, $Plan)
    $width = $Canvas.Width
    $pixels = $Canvas.Pixels.Clone()
    $fg = $Canvas.Art.Foreground
    $bg = $Canvas.Art.Background
    $overlay = @{}
    if ($null -ne $Plan -and $script:Prefs.Highlight -eq 'Ein') {
        for ($i = 1; $i -lt $Plan.Path.Count; $i++) {
            $key = $Plan.Path[$i - 1] + '-' + $Plan.Path[$i]
            $tone = if ($i -le [int]$Plan.Passed) { 'i' } else { 'route' }
            foreach ($index in $Canvas.Tracks[$key]) { $pixels[$index] = $tone }
        }
    }
    foreach ($station in $Canvas.Network.Stations.Values) {
        $id = $station.Id
        $point = $Canvas.Points[$id]
        if (-not $point.Inside) { continue }
        # Nachbarorte bleiben als Orientierungspunkte am selben Gleis sichtbar.
        if (-not $Canvas.View.Stations.Contains($id) -and $id -ne $Start -and $id -notin $Plan.Path) {
            $overlay[$point.Y * $width + $point.X] = @(($bg['ink'] + $fg['muted'] + '·'), 1)
            continue
        }
        $node = if ($station.Detail -and $Canvas.View.Depth -eq 0) { '•' } else { '●' }
        $paper = 'ink'
        $pen = 'label'
        $prefix = '  '
        if (-not $point.Open) { $node = '×'; $pen = 'muted' }
        if ($script:Prefs.Highlight -eq 'Ein' -and $Plan -and $id -in $Plan.Path) { $node = '◆'; $pen = 'route' }
        if ($id -eq $Start) { $node = '◆'; $paper = 'origin'; $pen = 'ink' }
        if ($id -eq $Focus) {
            $prefix = '▶ '
            $paper = 'focus'
            $pen = 'ink'
            if ($point.Open) { $node = '◉' }
        }
        $label = $prefix + $station.Name + ' '
        $onRoute = $id -eq $Start -or $id -in $Plan.Path
        $showName = $id -eq $Focus -or ($onRoute -and $script:Prefs.Labels -ne 'Nur Fokus') -or
            ($script:Prefs.Labels -eq 'Alle' -and ($Canvas.View.Depth -gt 0 -or -not $station.Detail))
        if ($showName -and $Canvas.Labels.ContainsKey($id)) {
            $overlay[$Canvas.Labels[$id]] = @(($bg[$paper] + $fg[$pen] + $label), $label.Length)
        }
        $marker = if ($paper -eq 'ink') { $pen } else { $paper }
        $overlay[$point.Y * $width + $point.X] = @(($bg['ink'] + $fg[$marker] + $node), 1)
    }
    # Eine Terminalzelle trägt oben die Vordergrundfarbe und unten die
    # Hintergrundfarbe. Unveränderte Farbkanäle brauchen keinen neuen SGR-Code.
    for ($row = 0; $row -lt $Canvas.Rows; $row++) {
        $line = [System.Text.StringBuilder]::new()
        $lastTop = $lastBottom = ''
        for ($col = 0; $col -lt $width; $col++) {
            $text = $overlay[$row * $width + $col]
            if ($null -ne $text) {
                [void]$line.Append($text[0])
                $col += $text[1] - 1
                $lastTop = $lastBottom = ''
                continue
            }
            $index = 2 * $row * $width + $col
            $top = $pixels[$index]
            $bottom = $pixels[$index + $width]
            if ($top -cne $lastTop) { [void]$line.Append($fg[$top]); $lastTop = $top }
            if ($bottom -cne $lastBottom) { [void]$line.Append($bg[$bottom]); $lastBottom = $bottom }
            [void]$line.Append('▀')
        }
        $line.ToString() + $PSStyle.Reset
    }
}
