#requires -Version 7.6
# Zeichnungen werden aus Dateien gelesen. Die Nummer ist die echte Wagenposition.
function Format-VisualSpriteRow {
    param([string]$Mask, [string]$BodyRole)
    $roleBySymbol = @{
        D = 'Dach'; B = $BodyRole; W = 'Fenster'; R = 'Streifen'
        K = 'Raeder'; H = 'Heilung'; X = 'Schaden'
    }
    $line = [System.Text.StringBuilder]::new()
    foreach ($run in [regex]::Matches($Mask, '(.)\1*')) {
        $symbol = [string]$run.Groups[1].Value
        if ($symbol -eq '.') { [void]$line.Append(' ' * $run.Length) }
        else { [void]$line.Append((Format-VisualColor ('█' * $run.Length) $roleBySymbol[$symbol])) }
    }
    return $line.ToString()
}

function Format-VisualSprite {
    param([string]$Name, [string]$Role, [switch]$Styled, [switch]$Mini)
    $spriteWidth = if ($Mini) { 9 } else { 15 }
    $colorRows = if ($Mini) { $script:VisualMiniSprites[$Name] } else { $script:VisualSprites[$Name] }
    $asciiRows = if ($Mini) { $script:VisualMiniAscii[$Name] } else { $script:VisualAscii[$Name] }
    if ($Styled -and (Test-CuiAnsiSupport)) {
        foreach ($mask in $colorRows) { Format-VisualSpriteRow $mask $Role }
    }
    else {
        foreach ($line in $asciiRows) { ([string]$line).PadRight($spriteWidth).Substring(0,$spriteWidth) }
    }
}

function Get-WagonVisual($Wagon) {
    $role = switch ([string]$Wagon.Kind) {
        'First' { 'ErsteKlasse' }
        'Restaurant' { 'Restaurant' }
        default { 'ZweiteKlasse' }
    }
    $label = switch ([string]$Wagon.Kind) {
        'First' { '1.KL' }
        'Restaurant' { 'REST' }
        default { '2.KL' }
    }
    $spriteName = $role
    if ([int]$Wagon.Decks -gt 1) { $spriteName = 'Doppelstock'; $label += '/2' }
    if ($Wagon.Derailed) { $spriteName = 'Entgleist'; $role = 'Schaden'; $label = 'XX' }
    return [pscustomobject]@{ Name = $spriteName; Role = $role; Label = $label }
}

function Format-TrainArt {
    param($Train, [int]$MaxWidth = 0, [switch]$Compact, [switch]$Styled, [switch]$FacingRight, [switch]$Enemy, [switch]$Mini)
    if ($MaxWidth -le 0) { $MaxWidth = Get-DisplayWidth }
    $useColor = $Styled -and (Test-CuiAnsiSupport)
    $locomotiveName = if ($FacingRight) { 'LokRechts' } else { 'LokLinks' }
    $locomotiveRole = if ($Enemy) { 'Gegner' } else { 'Spieler' }
    $locomotiveLabel = if ($FacingRight) { 'LOK>' } else { '<LOK' }
    $segments = [System.Collections.Generic.List[object]]::new()
    $segments.Add([pscustomobject]@{ Name = $locomotiveName; Role = $locomotiveRole; Label = $locomotiveLabel })
    $wagonNumber = 0
    foreach ($wagon in @($Train.Wagons)) {
        $wagonNumber++
        $wagonVisual = Get-WagonVisual $wagon
        $wagonVisual.Label = ('{0}:{1}' -f $wagonNumber, $wagonVisual.Label)
        $segments.Add($wagonVisual)
    }
    $orderedSegments = @($segments.ToArray())
    if ($FacingRight) { [array]::Reverse($orderedSegments) }
    if ($Compact -or $MaxWidth -lt 16) {
        $currentLine = ''
        $currentWidth = 0
        foreach ($segment in $orderedSegments) {
            $plainSegment = '[' + $segment.Label + ']'
            $displaySegment = if ($useColor) { Format-VisualColor $plainSegment $segment.Role } else { $plainSegment }
            if ($currentWidth -gt 0 -and ($currentWidth + 1 + $plainSegment.Length) -gt $MaxWidth) {
                $currentLine; $currentLine = ''; $currentWidth = 0
            }
            if ($currentWidth -gt 0) { $currentLine += '-'; $currentWidth++ }
            $currentLine += $displaySegment
            $currentWidth += $plainSegment.Length
        }
        if ($currentWidth -gt 0) { $currentLine }
        return
    }
    # Bei wenig Platz bleiben echte Zeichnungen sichtbar: 9 statt 15 Zellen pro Wagen.
    $useMini = $Mini -or ($orderedSegments.Count * 16 - 1 -gt $MaxWidth -and $orderedSegments.Count * 10 - 1 -le $MaxWidth)
    $spriteWidth = if ($useMini) { 9 } else { 15 }
    $spriteHeight = if ($useMini) { 3 } else { 5 }
    $segmentsPerRow = [Math]::Max(1, [int][Math]::Floor(($MaxWidth + 1) / ($spriteWidth + 1)))
    for ($firstSegment = 0; $firstSegment -lt $orderedSegments.Count; $firstSegment += $segmentsPerRow) {
        $lastSegment = [Math]::Min($orderedSegments.Count - 1, $firstSegment + $segmentsPerRow - 1)
        $drawings = @(for ($segmentIndex = $firstSegment; $segmentIndex -le $lastSegment; $segmentIndex++) {
            $segment = $orderedSegments[$segmentIndex]
            [pscustomobject]@{ Lines = @(Format-VisualSprite $segment.Name $segment.Role -Styled:$useColor -Mini:$useMini); Label = $segment.Label; Role = $segment.Role }
        })
        for ($artRow = 0; $artRow -lt $spriteHeight; $artRow++) {
            $connector = if ($artRow -eq ($spriteHeight - 2)) { '-' } else { ' ' }
            ($drawings | ForEach-Object { $_.Lines[$artRow] }) -join $connector
        }
        $labels = @(foreach ($drawing in $drawings) {
            $label = $drawing.Label.PadRight($spriteWidth)
            if ($useColor) { Format-VisualColor $label $drawing.Role } else { $label }
        })
        $labels -join ' '
    }
}

function Test-CompactTrainArt($Train, [int]$Width, [int]$Height) {
    $perRow = [Math]::Max(1,[int][Math]::Floor(($Width + 1) / 10))
    # Eine grosse Zeichnung pro Zug. Lange Züge bleiben vollständig als Kurzform sichtbar.
    return ($Height -lt 23 -or $perRow -lt (@($Train.Wagons).Count + 1))
}
function Show-TrainArt($Train) {
    $width = Get-DisplayWidth
    $compact = Test-CompactTrainArt $Train $width (Get-DisplayHeight)
    foreach ($line in @(Format-TrainArt -Train $Train -MaxWidth $width -Compact:$compact -Styled -Mini:((Get-DisplayHeight) -lt 34))) { Say $line }
}

# Titelzeichnung wird nur angezeigt, wenn sie ohne Umbruch passt.
function Show-TitleArt {
    if ((Get-DisplayHeight) -lt 25) { return }
    $width = Get-DisplayWidth
    if (@($script:VisualTitle | Where-Object { $_.Length -gt $width }).Count -gt 0) { return }
    for ($rowIndex = 0; $rowIndex -lt $script:VisualTitle.Count; $rowIndex++) {
        $role = if ($rowIndex -eq 3 -or $rowIndex -eq 4) { 'Raeder' } elseif ($rowIndex -eq 2) { 'Titel' } else { 'Fenster' }
        Say (Format-VisualColor $script:VisualTitle[$rowIndex] $role)
    }
}
