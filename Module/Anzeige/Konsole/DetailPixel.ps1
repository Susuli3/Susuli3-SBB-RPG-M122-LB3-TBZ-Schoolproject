#requires -Version 7.6
# Je zwei vertikale Bildpunkte teilen eine Terminalzelle. Keine Skalierung der Karten.
function Import-DetailMask {
    param([string]$Path, [string[]]$Original, [switch]$ProductIcon)
    $mask = @(Get-Content -LiteralPath $Path -Encoding utf8)
    # Produkt-Icons sind bewusst grösser; die klassische Maske bleibt separat.
    $expectedHeight = if ($ProductIcon) { 8 } else { 2 * $Original.Count }
    $expectedWidth = if ($ProductIcon) { 8 } else { $Original[0].Length }
    if ($mask.Count -ne $expectedHeight -or
        @($mask | Where-Object { $_.Length -ne $expectedWidth -or $_ -notmatch '^[.DBWRKHXSMNPY]+$' }).Count -gt 0) {
        throw "Ungültige Detailmaske: $Path"
    }
    return $mask
}

function Get-DetailPixelRole([string]$Symbol, [string]$BodyRole) {
    switch ($Symbol) {
        'D' { 'Dach' }; 'B' { $BodyRole }; 'W' { 'Fenster' }; 'R' { 'Streifen' }
        'K' { 'Raeder' }; 'S' { 'Schiene' }; 'M' { 'Spieler' }; 'N' { 'Dunkel' }
        'P' { 'Linie' }; 'Y' { 'ErsteKlasse' }; 'H' { 'Heilung' }; 'X' { 'Schaden' }
        default { '' }
    }
}

# Nur SGR-Farben; jede farbige Folge endet mit Reset. Panel-Hintergründe
# werden von Format-CuiPanelLine wiederhergestellt. Transparenz bleibt frei.
function Format-DetailPixelRow {
    param([string]$Upper, [string]$Lower, [string]$BodyRole, [switch]$Styled)
    if ($Upper.Length -ne $Lower.Length) { throw 'Pixelzeilen haben verschiedene Breiten.' }
    $useColor = $Styled -and (Test-CuiAnsiSupport)
    $line = [System.Text.StringBuilder]::new()
    $column = 0
    while ($column -lt $Upper.Length) {
        $upperPixel = [string]$Upper[$column]
        $lowerPixel = [string]$Lower[$column]
        $run = 1
        while (($column + $run) -lt $Upper.Length -and
            $Upper[$column + $run] -eq $Upper[$column] -and $Lower[$column + $run] -eq $Lower[$column]) { $run++ }
        if ($upperPixel -eq '.' -and $lowerPixel -eq '.') { [void]$line.Append(' ' * $run) }
        else {
            $glyph = if ($upperPixel -eq '.') { '▄' } elseif ($lowerPixel -eq '.' -or $upperPixel -ne $lowerPixel) { '▀' } else { '█' }
            $foregroundRole = if ($upperPixel -eq '.') { Get-DetailPixelRole $lowerPixel $BodyRole } else { Get-DetailPixelRole $upperPixel $BodyRole }
            if ($useColor) {
                $foreground = [Convert]::ToInt32($script:VisualTheme[$foregroundRole].Substring(1),16)
                [void]$line.Append($PSStyle.Foreground.FromRgb($foreground))
                if ($glyph -eq '▀' -and $lowerPixel -ne '.') {
                    $backgroundRole = Get-DetailPixelRole $lowerPixel $BodyRole
                    $background = [Convert]::ToInt32($script:VisualTheme[$backgroundRole].Substring(1),16)
                    [void]$line.Append($PSStyle.Background.FromRgb($background))
                }
            }
            [void]$line.Append($glyph * $run)
            if ($useColor) { [void]$line.Append($PSStyle.Reset) }
        }
        $column += $run
    }
    return $line.ToString()
}

# Der Detailmodus benötigt unabhängige Vorder- und Hintergrundfarben; klassische Masken sichern einen lesbaren Fallback.
function Format-DetailSprite {
    param([string[]]$Original, [string[]]$Detail, [string]$Role, [switch]$Styled)
    if ($Styled -and (Test-CuiAnsiSupport) -and $env:SBB_JRPG_CLASSIC_PIXELS -ne '1' -and $script:Prefs.Pixels -ne 'Klassisch') {
        for ($row = 0; $row -lt $Detail.Count; $row += 2) {
            Format-DetailPixelRow -Upper $Detail[$row] -Lower $Detail[$row + 1] -BodyRole $Role -Styled
        }
    }
    else {
        foreach ($mask in $Original) { Format-VisualSpriteRow $mask $Role -Styled:$Styled }
    }
}
