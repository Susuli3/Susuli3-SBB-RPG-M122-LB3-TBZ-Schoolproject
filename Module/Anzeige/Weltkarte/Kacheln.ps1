#requires -Version 7.6
# Tiled-Profil: eine eingebettete Farbtabelle, ungedrehte Kacheln,
# CSV-Ebenen von unten nach oben. GID 0 lässt die untere Ebene stehen.
function Import-JrpgTerrain([string]$Path) {
    $map = (Read-JrpgXml $Path).DocumentElement
    if ($map.width -ne '120' -or $map.height -ne '48') { throw 'Reliefgrösse muss 120 × 48 sein.' }
    $colors = @{}
    foreach ($tile in $map.tileset.tile) {
        $colors[[int]$tile.id + [int]$map.tileset.firstgid] = $tile.SelectSingleNode('properties/property[@name="Farbe"]').GetAttribute('value')
    }
    $cells = [string[]]::new(5760)
    foreach ($layer in $map.SelectNodes('layer')) {
        if ($layer.visible -eq '0') { continue }
        $values = $layer.SelectSingleNode('data').InnerText.Trim() -split ','
        if ($layer.SelectSingleNode('data').GetAttribute('encoding') -ne 'csv' -or $values.Count -ne $cells.Length) { throw 'Ungültige TMX-Ebene.' }
        for ($i = 0; $i -lt $values.Count; $i++) {
            $gid = [int]$values[$i]
            if ($gid -eq 0) { continue }
            if (-not $colors.ContainsKey($gid)) { throw "Fehlende Kachel $gid" }
            $cells[$i] = $colors[$gid]
        }
    }
    for ($i = 0; $i -lt $cells.Length; $i += 120) {
        $cells[($i)..($i + 119)] -join ''
    }
}

# Das Wappen erst auf die fertige Bildfläche setzen. Ungerade Kantenlängen
# haben eine eindeutige Mitte, auch wenn das Relief gestaucht wurde.
function Set-JrpgFlag([string[]]$Pixels, [int]$Width, [int]$Rows) {
    $size = if ($Rows -ge 26) { 13 } elseif ($Rows -ge 20) { 11 } else { 7 }
    if (-not $script:FlagRects) {
        $file = Join-Path $PSScriptRoot '../../../Assets/Karten/Schweizerkreuz.svg'
        $script:FlagRects = (Read-JrpgXml $file).DocumentElement.rect
    }
    foreach ($rect in $script:FlagRects) {
        $color = if ($rect.fill -eq '#FFFFFF') { 'z' } else { 'r' }
        $left = [int][Math]::Round([int]$rect.x * $size / 15.0)
        $top = [int][Math]::Round([int]$rect.y * $size / 15.0)
        $right = [int][Math]::Round(([int]$rect.x + [int]$rect.width) * $size / 15.0)
        $bottom = [int][Math]::Round(([int]$rect.y + [int]$rect.height) * $size / 15.0)
        for ($y = $top; $y -lt $bottom; $y++) {
            for ($x = $left; $x -lt $right; $x++) {
                $Pixels[($y + 1) * $Width + $x + 2] = $color
            }
        }
    }
}
