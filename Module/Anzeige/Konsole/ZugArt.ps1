#requires -Version 7.6
# Zeichnungen werden aus Dateien gelesen. Die Nummer ist die echte Wagenposition.
function Format-VisualSpriteRow {
    param([string]$Mask, [string]$BodyRole, [switch]$Styled)
    $roleBySymbol = @{
        D = 'Dach'; B = $BodyRole; W = 'Fenster'; R = 'Streifen'
        K = 'Raeder'; S = 'Schiene'; M = 'Dach'; N = 'Dunkel'; P = 'Linie'; Y = 'ErsteKlasse'; H = 'Heilung'; X = 'Schaden'
    }
    $line = [System.Text.StringBuilder]::new()
    foreach ($run in [regex]::Matches($Mask, '(.)\1*')) {
        $symbol = [string]$run.Groups[1].Value
        if ($symbol -eq '.') { [void]$line.Append(' ' * $run.Length) }
        else {
            $pixels = '█' * $run.Length
            if ($Styled) { $pixels = Format-VisualColor $pixels $roleBySymbol[$symbol] }
            [void]$line.Append($pixels)
        }
    }
    return $line.ToString()
}

# Die Grössenwahl bestimmt ausschliesslich die Maske. Werte und Reihenfolge des Zuges bleiben unangetastet.
function Format-VisualSprite {
    param([string]$Name, [string]$Role, [switch]$Styled, [switch]$Mini, [switch]$Micro)
    $folder = if ($Micro) { 'Mikro' } elseif ($Mini) { 'Kompakt' } else { 'Zuege' }
    # In sechs Spalten unterscheiden sich die drei Wagen durch ihre Farbrolle.
    $mask = if ($Micro -and $Name -in 'ErsteKlasse','ZweiteKlasse','Restaurant') { 'Wagen' } else { $Name }
    $original = $script:VisualOriginal[$folder][$mask]
    $detail = $script:VisualDetail[$folder][$mask]
    $rows = Format-DetailSprite -Original $original -Detail $detail -Role $Role -Styled:$Styled
    if ($script:DisplaySession.Active -eq 'Avalonia' -and $Styled) {
        # Breitenneutrale Markierung für den Lichtreflex. Nie ans Terminal senden.
        foreach ($row in $rows) { "`e[901m$row`e[902m" }
    } else { $rows }
}

# Der Wagentyp bestimmt die Farbe; Doppelstock und Entgleisung überschreiben nur die visuelle Maske.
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
    # Kleinere Pixelmasken statt ASCII-Kurzform. Lange Züge umbrechen vollständig.
    switch ($script:Prefs.Size) {
        'Klein' { $Compact = $true }
        'Mittel' { $Mini = $true }
        'Adaptiv' {
            $Mini = $segments.Count * 16 -gt $MaxWidth
            $Compact = $Compact -or $segments.Count * 10 -gt $MaxWidth
        }
    }
    $useMicro = $Compact -or $MaxWidth -lt 16
    $useMini = -not $useMicro -and $Mini
    $spriteWidth = if ($useMicro) { 6 } elseif ($useMini) { 9 } else { 15 }
    $spriteHeight = if ($useMicro -or $useMini) { 3 } else { 5 }
    $segmentsPerRow = [Math]::Max(1, [int][Math]::Floor(($MaxWidth + 1) / ($spriteWidth + 1)))
    for ($firstSegment = 0; $firstSegment -lt $orderedSegments.Count; $firstSegment += $segmentsPerRow) {
        $lastSegment = [Math]::Min($orderedSegments.Count - 1, $firstSegment + $segmentsPerRow - 1)
        $drawings = @(for ($segmentIndex = $firstSegment; $segmentIndex -le $lastSegment; $segmentIndex++) {
            $segment = $orderedSegments[$segmentIndex]
            [pscustomobject]@{ Lines = @(Format-VisualSprite $segment.Name $segment.Role -Styled:$useColor -Mini:$useMini -Micro:$useMicro); Label = $segment.Label; Role = $segment.Role }
        })
        for ($artRow = 0; $artRow -lt $spriteHeight; $artRow++) {
            $connector = if ($artRow -eq ($spriteHeight - 2)) { if ($useColor) { Format-VisualColor '▪' 'Raeder' } else { '▪' } } else { ' ' }
            ($drawings | ForEach-Object { $_.Lines[$artRow] }) -join $connector
        }
        $labels = @(foreach ($drawing in $drawings) {
            $label = if ($useMicro -and $drawing.Label.Length -gt $spriteWidth) { $drawing.Label.Substring(0,$spriteWidth) } else { $drawing.Label.PadRight($spriteWidth) }
            if ($useColor) { Format-VisualColor $label $drawing.Role } else { $label }
        })
        $labels -join ' '
        if ($lastSegment -lt $orderedSegments.Count - 1) { '' }
    }
}

function Test-CompactTrainArt($Train, [int]$Width, [int]$Height) {
    # Grosse Pixelmasken bleiben erhalten. Nur extreme Enge erzwingt Mikro-Sprites.
    return ($Width -lt 16)
}
function Show-TrainArt($Train) {
    $width = Get-DisplayWidth
    $compact = Test-CompactTrainArt $Train $width (Get-DisplayHeight)
    Write-GameMessage ''
    foreach ($line in @(Format-TrainArt -Train $Train -MaxWidth $width -Compact:$compact -Styled -Mini:($width -lt 32))) { Show-CenteredLine $line }
    Write-GameMessage ''
}

# Die Titelgrafik besitzt eine eigene Pixelmaske und wird proportional zur Fläche gewählt.
function Show-TitleArt {
    $width = Get-DisplayWidth
    $height = Get-DisplayHeight
    if ($width -ge $script:VisualOriginal.Umgebung.Titel[0].Length -and $height -ge 36) {
        foreach ($row in @(Format-DetailSprite -Original $script:VisualOriginal.Umgebung.Titel -Detail $script:VisualDetail.Umgebung.Titel -Role 'Spieler' -Styled)) {
            if ($script:DisplaySession.Active -eq 'Avalonia') { $row = "`e[901m$row`e[902m" }
            Show-CenteredLine $row
        }
    }
    else {
        $mini = $height -lt 24 -or $width -lt 48
        $names = @('ZweiteKlasse','LokRechts')
        $drawings = @(foreach ($name in $names) { [pscustomobject]@{ Lines = @(Format-VisualSprite $name 'Spieler' -Styled -Mini:$mini) } })
        for ($rowIndex = 0; $rowIndex -lt $drawings[0].Lines.Count; $rowIndex++) {
            Show-CenteredLine (($drawings | ForEach-Object { $_.Lines[$rowIndex] }) -join ' ')
        }
    }
}

function Show-GameTitleScreen([System.Collections.IDictionary]$Options) {
    $height = Get-DisplayHeight
    $showLargeLogo = $height -ge 44 -and (Get-DisplayWidth) -ge $script:VisualOriginal.Umgebung.Logo[0].Length
    $estimatedHeight = if ($showLargeLogo) { 34 } elseif ($height -ge 36 -and (Get-DisplayWidth) -ge $script:VisualOriginal.Umgebung.Titel[0].Length) { 27 } else { 17 }
    $topMargin = [Math]::Max(0,[int][Math]::Floor(($height - $estimatedHeight) / 2))
    for ($rowIndex = 0; $rowIndex -lt $topMargin; $rowIndex++) { Write-GameMessage '' }
    $displayName = if ($script:DisplaySession.Active -eq 'Avalonia') { 'Avalonia' } else { 'Terminal' }
    Show-JrpgScreen 'Titel' @{
        Large = $showLargeLogo
        Subtitle = Get-GameText 'Visual.TitelUnterzeile'
        Version = Format-CuiAccent "$(Get-JrpgVersion)   •   PowerShell 7.6 LTS   •   $displayName" 'NebenText'
        Options = @(foreach ($key in $Options.Keys) {
            [pscustomobject]@{ Key = $key; Label = $Options[$key] }
        })
    }
}

# Ein kleines Szenenbild neben der Überschrift; bei wenig Platz bleibt die farbige Kopfzeile.
function Show-SceneHeader([string]$Title, [string]$Scene) {
    $width = Get-DisplayWidth
    if ((Get-DisplayHeight) -lt 42 -or $width -lt 70 -or -not $script:VisualOriginal.Umgebung.ContainsKey($Scene)) {
        Show-Section $Title
        return
    }
    $sceneRole = if ($Scene -eq 'Shop') { 'Restaurant' } elseif ($Scene -eq 'Depot') { 'Spieler' } else { 'Auswahl' }
    $sceneRows = @(Format-DetailSprite -Original $script:VisualOriginal.Umgebung[$Scene] -Detail $script:VisualDetail.Umgebung[$Scene] -Role $sceneRole -Styled)
    $titleRows = @(Split-DisplayText -Text $Title -Width ($width - 20))
    $rowCount = [Math]::Max($sceneRows.Count,$titleRows.Count)
    $titleStart = [int][Math]::Floor(($rowCount - $titleRows.Count) / 2)
    for ($rowIndex = 0; $rowIndex -lt $rowCount; $rowIndex++) {
        $sceneLine = if ($rowIndex -lt $sceneRows.Count) { $sceneRows[$rowIndex] } else { ' ' * 14 }
        $titleIndex = $rowIndex - $titleStart
        $titleLine = if ($titleIndex -ge 0 -and $titleIndex -lt $titleRows.Count) { Format-CuiAccent $titleRows[$titleIndex] 'Titel' } else { '' }
        Write-GameMessage (Format-CuiPanelLine -Text ('  ' + $sceneLine + '   ' + $titleLine) -Width $width)
    }
    Write-GameMessage ''
}
