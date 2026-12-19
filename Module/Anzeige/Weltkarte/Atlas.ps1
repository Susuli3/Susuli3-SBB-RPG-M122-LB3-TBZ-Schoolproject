#requires -Version 7.6
# Kamera auf einen Ausschnitt setzen. Die Streckenplanung arbeitet weiter
# im vollständigen Netz, auch wenn ein Zwischenhalt ausserhalb des Bildes liegt.
function Format-AtlasRelief {
    param($Network, $Point, [int]$Depth, [int]$Width, [int]$Rows, $Plan, $Open)
    $art = Get-WorldMapArt
    $height = 2 * $Rows
    $spanX = @(119, 41, 15)[$Depth]
    $spanY = @(47, 19, 9)[$Depth]
    $x0 = [Math]::Clamp([int]$Point.X - [int]($spanX / 2), 0, (119 - $spanX))
    $y0 = [Math]::Clamp([int]$Point.Y - [int]($spanY / 2), 0, (47 - $spanY))
    $pixels = [string[]]::new($Width * $height)
    for ($y = 0; $y -lt $height; $y++) {
        $row = $art.Terrain[$y0 + [int]($spanY * $y / ($height - 1))]
        for ($x = 0; $x -lt $Width; $x++) {
            $pixels[$y * $Width + $x] = [string]$row[$x0 + [int]($spanX * $x / ($Width - 1))]
        }
    }
    $coords = @{}
    foreach ($station in $Network.Stations.Values) {
        $coords[$station.Id] = @{
            X = [int](($station.X - $x0) * ($Width - 1) / $spanX)
            Y = [int](($station.Y - $y0) * ($height - 1) / $spanY)
        }
    }
    $route = @{}
    if ($Plan -and $script:Prefs.Highlight -eq 'Ein') {
        for ($i = 1; $i -lt $Plan.Path.Count; $i++) {
            $route[$Plan.Path[$i - 1] + $Plan.Path[$i]] = $true
            $route[$Plan.Path[$i] + $Plan.Path[$i - 1]] = $true
        }
    }
    foreach ($edge in $Network.Edges) {
        $a = $coords[$edge.From]
        $b = $coords[$edge.To]
        $dx = $b.X - $a.X
        $dy = $b.Y - $a.Y
        $steps = [Math]::Max(1, [Math]::Max([Math]::Abs($dx), [Math]::Abs($dy)))
        $pen = if ($route[$edge.From + $edge.To]) { 'route' } else { 'q' }
        for ($i = 0; $i -le $steps; $i++) {
            $x = $a.X + [int]($dx * $i / $steps)
            $y = $a.Y + [int]($dy * $i / $steps)
            if ($x -lt 0 -or $x -ge $Width -or $y -lt 0 -or $y -ge $height) { continue }
            $offset = $y * $Width + $x
            if ($pixels[$offset] -ne 'route') { $pixels[$offset] = $pen }
        }
    }
    foreach ($station in $Network.Stations.Values) {
        $pt = $coords[$station.Id]
        if ($pt.X -lt 0 -or $pt.X -ge $Width -or $pt.Y -lt 0 -or $pt.Y -ge $height) { continue }
        $pixels[$pt.Y * $Width + $pt.X] = if ($station.Region -in $Open) { 'track' } else { 'muted' }
    }
    if ($Depth -eq 0) { Set-JrpgFlag $pixels $Width $Rows }
    $selected = $coords[$Point.Id]
    $cx = [Math]::Clamp([int]$selected.X, 2, ($Width - 3))
    $cy = [Math]::Clamp([int]$selected.Y, 2, ($height - 3))
    foreach ($delta in @(1, 2, $Width, (2 * $Width))) {
        $pixels[$cy * $Width + $cx - $delta] = 'origin'
        $pixels[$cy * $Width + $cx + $delta] = 'origin'
    }
    $pixels[$cy * $Width + $cx] = 'z'
    # Gleicher Halbpixel-Renderer wie bei der grossen Übersicht.
    $canvas = @{ Width=$Width; Rows=$Rows; Art=$art; Pixels=$pixels; Network=@{Stations=[ordered]@{}} }
    Format-WorldMapPixels $canvas '' '' $null
}

function Read-AtlasStation {
    param($Network, $Access, [string]$Focus, [string]$Start = '', [hashtable]$Plans = @{})
    Clear-ScreenSafe
    $path = @()
    $depth = 0
    $keyboard = Test-KeyboardNavigation
    $fields = @('Canton','City','Name')
    $all = @($Network.Stations.Values)
    while ($true) {
        $pool = $all
        if ($depth -ge 1) { $pool = @($pool | Where-Object { $_.Canton -eq $path[0] }) }
        if ($depth -ge 2) { $pool = @($pool | Where-Object { $_.City -eq $path[1] }) }
        $field = $fields[$depth]
        $groups = @($pool | Group-Object -Property $field | Sort-Object Name)
        $index = 0
        for ($j = 0; $j -lt $groups.Count; $j++) {
            if ($Focus -in $groups[$j].Group.Id) { $index = $j; break }
        }
        while ($true) {
            $group = $groups[$index]
            $point = $group.Group | Where-Object { $_.Id -eq $Focus } | Select-Object -First 1
            if (-not $point) { $point = $group.Group[0] }
            $Focus = $point.Id
            $plan = $Plans[$Focus]
            $width = [Math]::Min(116, (Get-DisplayWidth))
            $height = Get-DisplayHeight
            $visual = $keyboard -and (Test-CuiAnsiSupport) -and $width -ge 52 -and $height -ge 19
            $level = @('Kanton','Stadt','Bahnhof')[$depth]
            $crumb = (@('Schweiz') + $path) -join '  /  '
            $info = if ($depth -lt 2) {
                ($group.Group.Name -join '  ·  ')
            } elseif ($point.Region -notin $Access.Open) {
                $gate = $Access.Regions[$point.Region]
                "Gesperrt · $($gate.RequiredCategory) · Stufe $($gate.MinimumLevel) · Ruf $($gate.MinimumReputation) · Boss $($gate.RequiredBoss)"
            } elseif ($Focus -eq $Start) { 'Hier steht dein Zug.' }
            elseif ($plan) { "Ab $($Network.Stations[$Start].Name) · lokal $($plan.Turns) Runden · Enter prüft den Fahrplan" }
            else { "Start in $($point.Name) wählen" }
            $side = if ($Start) { 'ZIEL' } else { 'START' }
            $lines = @(
                Format-WorldMapBar "WELTKARTE · $side" "$level  $($index + 1) / $($groups.Count)" $width 'NebenText'
                Format-CuiAccent $crumb 'Titel'
                if ($visual) {
                    $rows = [Math]::Min(23, [Math]::Min($height - 13, [int]($width / 4)))
                    Format-AtlasRelief $Network $point $depth $width $rows $plan $Access.Open
                }
                $n = if ($keyboard) { [Math]::Min(5, [Math]::Max(1,$height - 8)) } else { $groups.Count }
                $first = [Math]::Max(0, [Math]::Min($index - 2, $groups.Count - $n))
                for ($i = $first; $i -lt [Math]::Min($first + $n, $groups.Count); $i++) {
                    $entry = $groups[$i]
                    $prefix = if (-not $keyboard) { "[$($i + 1)] " } elseif ($i -eq $index) { '▶ ' } else { '  ' }
                    $tag = if (@($entry.Group | Where-Object { $_.Region -in $Access.Open }).Count) { '' } else { ' · gesperrt' }
                    Format-CuiPanelLine ($prefix + $entry.Name + $tag) $width $(if ($i -eq $index) { 'Auswahl' } else { 'Text' })
                }
                Split-DisplayText $info $width
                if ($keyboard) { Format-CuiAccent '↑↓ wählen · → / Enter öffnen · ← / Esc zurück' 'NebenText' }
            )
            if ($visual) {
                $pad = ' ' * [int][Math]::Floor(((Get-CuiPhysicalWidth) - $width) / 2)
                $frame = [Text.StringBuilder]::new()
                [void]$frame.Append("`e[H")
                foreach ($line in $lines) { [void]$frame.Append("`e[2K$pad$line$($PSStyle.Reset)`r`n") }
                Write-JrpgRaw ($frame.ToString() + "`e[J")
            } else {
                Clear-ScreenSafe
                foreach ($line in $lines) { Write-GameMessage $line }
            }
            if ($keyboard) { $key = (Read-JrpgKey).Key.ToString() }
            else {
                $answer = Read-JrpgText 'Auswahl (0 zurück)'
                if ($answer -eq '0' -or -not $answer) { $key = 'Escape' }
                else {
                    $choice = ConvertTo-SelectionIndex $answer $groups.Count
                    if ($choice -lt 0) { continue }
                    $index = $choice
                    $group = $groups[$index]
                    $Focus = $group.Group[0].Id
                    $key = 'Enter'
                }
            }
            if ($key -in @('Escape','LeftArrow')) {
                if ($depth -eq 0) { return '' }
                $depth--
                if ($depth -eq 0) { $path = @() } else { $path = @($path[0]) }
                break
            }
            if ($key -in @('Enter','Spacebar','RightArrow')) {
                if ($depth -eq 2) {
                    if ($Network.Stations[$Focus].Region -in $Access.Open -and (-not $Start -or $Plans.ContainsKey($Focus))) { return $Focus }
                    continue
                }
                $path += $group.Name
                $depth++
                break
            }
            switch ($key) {
                'UpArrow' { $index = ($index + $groups.Count - 1) % $groups.Count }
                { $_ -in @('DownArrow','Tab') } { $index = ($index + 1) % $groups.Count }
                'Home' { $index = 0 }
                'End' { $index = $groups.Count - 1 }
                'H' { Show-GameHelp 'Weltkarte'; Clear-ScreenSafe }
            }
        }
    }
}
