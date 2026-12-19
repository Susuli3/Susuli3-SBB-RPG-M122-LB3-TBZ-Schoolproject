#requires -Version 7.6
# Eine Lok und die wirkliche Wagenreihenfolge. Jeder Wagen hat 10 Zeichen.
function Format-TrainArt {
    param($Train, [int]$MaxWidth = 0, [switch]$Compact)
    if ($MaxWidth -le 0) { $MaxWidth = Get-DisplayWidth }
    $compactSegments = [System.Collections.Generic.List[string]]::new()
    $compactSegments.Add('[LOK>]')
    $segments = [System.Collections.Generic.List[object]]::new()
    $segments.Add(@('  ______  ', ' /_||_|_> ', '  o----o  '))
    $wagonNumber = 0
    foreach ($wagon in @($Train.Wagons)) {
        $wagonNumber++
        $wagonType = switch ([string]$wagon.Kind) {
            'First' { '1.KL' }
            'Second' { '2.KL' }
            'Restaurant' { 'REST' }
            default { 'WAGN' }
        }
        $wagonLabel = ('{0}:{1}' -f $wagonNumber, $wagonType)
        $compactLabel = if ($wagon.Derailed) { "${wagonNumber}:XX" } elseif ([int]$wagon.Decks -gt 1) { $wagonLabel + '/2' } else { $wagonLabel }
        $compactSegments.Add('[' + $compactLabel + ']')
        $roof = if ($wagon.Derailed) { '  /____/  ' } elseif ([int]$wagon.Decks -gt 1) { ' |[][][]| ' } else { '  ______  ' }
        $body = if ($wagon.Derailed) { ' |  XX  | ' } else { ' |' + $wagonLabel.PadRight(6).Substring(0,6) + '| ' }
        # Nummer bleibt auch bei langen Zügen in der detaillierten Wagenliste erhalten.
        if ($wagonLabel.Length -gt 6 -and -not $wagon.Derailed) { $body = ' |' + $wagonType.PadRight(6) + '| ' }
        $wheels = if ($wagon.Derailed) { '   x  x   ' } else { '  o----o  ' }
        $segments.Add(@($roof, $body, $wheels))
    }
    if ($Compact) {
        $currentLine = ''
        foreach ($segment in $compactSegments) {
            if ($currentLine.Length -eq 0) { $currentLine = $segment; continue }
            if (($currentLine.Length + 1 + $segment.Length) -gt $MaxWidth) { $currentLine; $currentLine = $segment }
            else { $currentLine += '-' + $segment }
        }
        if ($currentLine.Length -gt 0) { $currentLine }
        return
    }
    $perRow = [Math]::Max(1, [int][Math]::Floor(($MaxWidth + 1) / 11))
    for ($start = 0; $start -lt $segments.Count; $start += $perRow) {
        $end = [Math]::Min($segments.Count - 1, $start + $perRow - 1)
        for ($artRow = 0; $artRow -lt 3; $artRow++) {
            $parts = @(for ($segmentIndex = $start; $segmentIndex -le $end; $segmentIndex++) { $segments[$segmentIndex][$artRow] })
            $connector = if ($artRow -eq 1) { '-' } else { ' ' }
            ($parts -join $connector).TrimEnd()
        }
    }
}
function Show-TrainArt($Train) {
    foreach ($line in @(Format-TrainArt -Train $Train -Compact:((Get-DisplayHeight) -lt 34))) { Say $line }
}
