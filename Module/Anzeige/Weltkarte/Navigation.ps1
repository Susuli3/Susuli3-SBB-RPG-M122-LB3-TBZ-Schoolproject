#requires -Version 7.6
# Pfeile zeigen auf nahe Bahnhöfe in Blickrichtung. Tab ist die eindeutige
# Reihenfolge für alle Bahnhöfe, auch wenn diese exakt hintereinander liegen.
function Get-NextWorldMapStation {
    param($Network, [string]$Focus, [string]$Key, [bool]$ListMode = $false)
    $ids = @($Network.Stations.Keys)
    $index = [array]::IndexOf($ids, $Focus)
    if ($Key -eq 'Home') { return $ids[0] }
    if ($Key -eq 'End') { return $ids[-1] }
    if ($Key -eq 'Tab' -or ($ListMode -and $Key -in @('DownArrow','RightArrow'))) {
        return $ids[($index + 1) % $ids.Count]
    }
    if ($Key -eq 'BackTab' -or ($ListMode -and $Key -in @('UpArrow','LeftArrow'))) {
        return $ids[($index + $ids.Count - 1) % $ids.Count]
    }
    $origin = $Network.Stations[$Focus]
    $best = [double]::PositiveInfinity
    $candidate = $Focus
    foreach ($station in $Network.Stations.Values) {
        $dx = $station.X - $origin.X
        $dy = $station.Y - $origin.Y
        switch ($Key) {
            'LeftArrow'  { $along = -$dx; $across = $dy }
            'RightArrow' { $along =  $dx; $across = $dy }
            'UpArrow'    { $along = -$dy; $across = $dx }
            'DownArrow'  { $along =  $dy; $across = $dx }
            default { return $Focus }
        }
        if ($along -le 0) { continue }
        $score = $along + 1.5 * [Math]::Abs($across) + 2.4 * $across * $across / $along
        if ($score -lt $best) { $candidate = $station.Id; $best = $score }
    }
    return $candidate
}

# Liefert nur die Stations-ID. Vorschau, Hilfe und Zurück ändern nie den Spielstand.
function Read-WorldMapStation {
    param($Network, $Access, [string]$Focus, [string]$Start = '', [hashtable]$Plans = @{}, [switch]$PickOnly)
    $keyboard = Test-KeyboardNavigation
    $ansi = $keyboard -and (Test-CuiAnsiSupport)
    $confirm = $false
    $canvas = $null
    $clear = $true
    $lastSize = ''
    try {
        if ($ansi) { Write-JrpgRaw ("`e[?25l") }
        while ($true) {
            $height = Get-DisplayHeight
            $width = Get-DisplayWidth
            $showMap = $ansi -and $width -ge 70 -and $height -ge 21
            $size = "$width/$height"
            if ($lastSize -ne $size) { $canvas = $null; $clear = $true; $lastSize = $size }
            if ($clear -or -not $ansi) { Clear-ScreenSafe; $clear = $false }
            $plan = $Plans[$Focus]
            if ($showMap) {
                if ($null -eq $canvas) {
                    $rows = [Math]::Min(30, [Math]::Min($height - 7, [int][Math]::Floor($width / 4.2)))
                    $mapWidth = [Math]::Min($width, [Math]::Min(148, 6 * $rows))
                    $canvas = New-WorldMapCanvas $Network $Access.Open $mapWidth $rows
                }
                $lines = @(Format-WorldMapScreen $canvas $Access $Focus $Start $plan $confirm)
            }
            else {
                $lines = @(Format-WorldMapList $Network $Access $Focus $Start $plan $confirm $width $height $keyboard)
            }

            if ($ansi) {
                # Komplettes Bild in einem Schreibvorgang. Keine Leerzeile am
                # unteren Fensterrand, damit die Konsole nicht scrollt.
                $indent = ' ' * [int][Math]::Floor(((Get-CuiPhysicalWidth) - (Get-CuiTextWidth $lines[0])) / 2)
                if (-not $showMap) { $indent = ' ' * (Get-CuiMargin) }
                $top = [Math]::Max(1, 1 + [int][Math]::Floor(($height - $lines.Count) / 2))
                $frame = [System.Text.StringBuilder]::new()
                if (-not $showMap) { [void]$frame.Append("`e[2J") }
                foreach ($line in $lines) {
                    [void]$frame.Append("`e[$top;1H`e[2K" + $indent + $line + $PSStyle.Reset)
                    $top++
                }
                Write-JrpgRaw ($frame.ToString())
            }
            else { foreach ($line in $lines) { Write-GameMessage $line } }

            if ($keyboard) {
                $pressed = (Read-JrpgKey)
                $key = $pressed.Key.ToString()
                if ($key -eq 'Tab' -and ($pressed.Modifiers -band [ConsoleModifiers]::Shift)) { $key = 'BackTab' }
            }
            else {
                $prompt = if ($confirm) { Get-GameText 'Weltkarte.JaNein' } else { Get-GameText 'Weltkarte.Auswahl' }
                $answer = ([string](Read-JrpgText $prompt)).Trim()
                if ($answer -in @('H','Z')) { $key = $answer }
                elseif (-not $answer -or $answer -eq '0') { $key = 'Escape' }
                elseif ($confirm) { $key = if ($answer -in @('J','Ja')) { 'Enter' } else { 'Escape' } }
                else {
                    $index = ConvertTo-SelectionIndex $answer $Network.Stations.Count
                    if ($index -lt 0) { continue }
                    $Focus = @($Network.Stations.Keys)[$index]
                    $key = 'Enter'
                }
            }
            if ($key -eq 'Escape') {
                if ($confirm) { $confirm = $false; continue }
                return ''
            }
            if ($key -eq 'Z' -and -not $confirm) {
                # Esc stellt den bisherigen Ausschnitt und die Auswahl wieder her.
                $picked = Read-AtlasStation $Network $Access $Focus $Start $Plans
                $clear = $true
                if (-not $picked) { continue }
                $Focus = $picked
                $key = 'Enter'
            }
            if ($key -eq 'H') {
                if ($ansi) { Write-JrpgRaw ("`e[?25h") }
                Show-GameHelp 'Weltkarte'
                if ($ansi) { Write-JrpgRaw ("`e[?25l") }
                $clear = $true
                continue
            }
            if ($key -in @('Enter','Spacebar')) {
                if ($Network.Stations[$Focus].Region -notin $Access.Open) { continue }
                if (-not $Start) { return $Focus }
                if (-not $Plans.ContainsKey($Focus)) { continue }
                if ($confirm -or $PickOnly) { return $Focus }
                $confirm = $true
                continue
            }
            if (-not $confirm) { $Focus = Get-NextWorldMapStation $Network $Focus $key (-not $showMap) }
        }
    }
    finally {
        if ($ansi) { Write-JrpgRaw ("`e[?25h" + $PSStyle.Reset) }
    }
}
