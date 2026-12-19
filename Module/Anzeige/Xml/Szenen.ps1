#requires -Version 7.6
# Eine Szene wird aus wiederholbaren Streifen und den echten Zugmasken
# zusammengesetzt. Punkte sind transparent. Ein Bild benötigt 20 Pixelzeilen.
function Show-DepartureScene($Train) {
    # Die Fahrt wurde schon gespeichert. Ein Grafikfehler darf die Bestätigung
    # des Spielstands nicht durch eine Fehlermeldung des Planers ersetzen.
    try { Show-JrpgDepartureFrames $Train }
    catch { Write-Verbose $_.Exception.Message }
}

function Show-JrpgDepartureFrames($Train) {
    if (-not (Test-ConsoleAnimation) -or -not (Test-CuiAnsiSupport)) { return }
    if (($env:SBB_JRPG_CLASSIC_PIXELS -eq '1' -or $script:Prefs.Pixels -eq 'Klassisch') -or (Get-DisplayHeight) -lt 14) { return }
    if ($script:Prefs.Scenery -eq 'Aus') { return }
    $base = Join-Path $script:UiRoot 'Assets/Szenen'
    $scene = (Read-JrpgXml (Join-Path $base 'Abfahrt.xml') (Join-Path $base 'Abfahrt.xsd')).DocumentElement
    $width = [Math]::Min((Get-DisplayWidth), 110)
    $sprites = @{}
    foreach ($layer in $scene.Layer) {
        if ($layer.sprite -notin @('Bergkamm','Tannen','Schienen')) { throw 'Unbekannte Ebene.' }
        $sprites[$layer.sprite] = @(Get-Content -LiteralPath (Join-Path $base "$($layer.sprite).txt") -Encoding utf8)
    }
    $car = 'ZweiteKlasse'
    if ($Train.Wagons.Count) { $car = (Get-WagonVisual $Train.Wagons[0]).Name }
    $frames = @(for ($tick = 0; $tick -lt [int]$scene.frames; $tick++) {
        $buffer = ('N' * (20 * $width)).ToCharArray()
        foreach ($part in $scene.SelectNodes('*')) {
            $y0 = [int]$part.top
            if ($part.LocalName -eq 'Train') {
                $travel = [int]$part.end - [int]$part.start
                $x0 = [int]$part.start + [int]($travel * $tick / ([int]$scene.frames - 1))
                $x0 += [Math]::Max(0, [int](($width - 48) / 2))
                for ($y = 0; $y -lt 10 -and ($y0 + $y) -lt 20; $y++) {
                    $mask = $script:VisualDetail.Zuege[$car][$y] + '.' + $script:VisualDetail.Zuege.LokRechts[$y]
                    for ($x = 0; $x -lt $mask.Length -and $x0 + $x -lt $width; $x++) {
                        if ($mask[$x] -ne '.') { $buffer[($y0 + $y) * $width + $x0 + $x] = $mask[$x] }
                    }
                }
                continue
            }
            $offset = if ($script:Prefs.Scenery -eq 'Ruhig') { 0 } else { $tick * [int]$part.speed }
            $rows = $sprites[$part.sprite]
            for ($y = 0; $y -lt $rows.Count -and ($y0 + $y) -lt 20; $y++) {
                $mask = $rows[$y]
                for ($x = 0; $x -lt $width; $x++) {
                    $pixel = $mask[($x + $offset) % $mask.Length]
                    if ($pixel -ne '.') { $buffer[($y0 + $y) * $width + $x] = $pixel }
                }
            }
        }
        $data = [string]::new($buffer)
        $lines = @(for ($row = 0; $row -lt 20; $row += 2) {
            $upper = $data.Substring($row * $width, $width)
            $lower = $data.Substring(($row + 1) * $width, $width)
            (' ' * [int][Math]::Floor(((Get-DisplayWidth) - $width) / 2)) + (Format-DetailPixelRow $upper $lower 'Spieler' -Styled)
        })
        [pscustomobject]@{ Lines = $lines }
    })
    Clear-ScreenSafe
    Show-CuiAnimationFrames $frames ([int]$scene.duration)
}
