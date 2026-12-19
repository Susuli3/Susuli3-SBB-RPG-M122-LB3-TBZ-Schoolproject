#requires -Version 7.6
# Produktkarten sind Anzeigeobjekte, keine Kaufaktionen.
# Verfügbarkeit und Preis kommen vom Shopmodell. Die Darstellung darf keinen Kauf auslösen.
function Show-WagonCatalogue {
    param([object[]]$Products)
    $width = Get-DisplayWidth
    $columnCount = [Math]::Min($Products.Count, [Math]::Max(1,[int][Math]::Floor(($width + 3) / 35)))
    if ($columnCount -eq 0) { return }
    $columnWidth = [int][Math]::Floor(($width - 3 * ($columnCount - 1)) / $columnCount)
    $cards = @(foreach ($product in $Products) {
        $visual = Get-WagonVisual ([pscustomobject]@{ Kind = $product.Kind; Decks = 1; Derailed = $false })
        $lines = @(foreach ($heading in @(Split-DisplayText -Text $(if (Test-KeyboardNavigation) { $product.Artikel } else { $product.Taste + ' ' + $product.Artikel }) -Width ($columnWidth - 4))) {
            Format-CuiAccent $heading 'Auswahl'
        })
        $lines += ''
        $lines += @(Format-VisualSprite $visual.Name $visual.Role -Styled -Mini:($columnWidth -lt 19))
        $lines += ''
        $priceRole = if ($product.CanBuy) { 'Gesundheit' } else { 'Warnung' }
        foreach ($priceLine in @(Split-DisplayText -Text ($product.Preis + ' | ' + $product.Availability) -Width ($columnWidth - 4))) {
            $lines += Format-CuiAccent $priceLine $priceRole
        }
        $lines += @(Split-DisplayText -Text $product.Wirkung -Width ($columnWidth - 4))
        [pscustomobject]@{ Key = $product.Taste.Trim([char[]]'[]'); Label = ($product.Artikel + ' | ' + $product.Preis); Lines = $lines }
    })
    Show-CuiCardGrid -Cards $cards -ColumnWidth $columnWidth -ColumnCount $columnCount -Compact:((Get-DisplayHeight) -lt 43) -Centered
}

# Fünf Verbesserungen passen auf breite Displays in eine Reihe. Bei weniger
# Platz vermeiden drei oder zwei Spalten die isolierte fünfte Karte.
function Get-ProductColumnCount([int]$Width, [int]$Count) {
    $columns = if ($Width -ge 162) { 5 } elseif ($Width -ge 96) { 3 } elseif ($Width -ge 63) { 2 } else { 1 }
    return [Math]::Min($Count,$columns)
}
# Icon und Text teilen eine Karte. Die Innenbreite berücksichtigt den Rahmen, Fokus und den festen Icon-Bereich.
function Show-ProductCards([object[]]$Products) {
    if ($Products.Count -eq 0) { return }
    $width = Get-DisplayWidth
    $columnCount = Get-ProductColumnCount -Width $width -Count $Products.Count
    $columnWidth = [int][Math]::Floor(($width - 3 * ($columnCount - 1)) / $columnCount)
    $useIcons = $columnWidth -ge 30
    $textWidth = if ($useIcons) { $columnWidth - 15 } else { $columnWidth - 5 }
    $cards = @(foreach ($product in $Products) {
        $lines = @(foreach ($heading in @(Split-DisplayText -Text $(if (Test-KeyboardNavigation) { $product.Artikel } else { $product.Taste + ' ' + $product.Artikel }) -Width $textWidth)) {
            Format-CuiAccent (' ' + $heading) 'Auswahl'
        })
        $lines += @(foreach ($price in @(Split-DisplayText -Text $product.Preis -Width $textWidth)) { Format-CuiAccent (' ' + $price) 'Warnung' })
        $lines += @(Split-DisplayText -Text $product.Wirkung -Width $textWidth | ForEach-Object { ' ' + $_ })
        if ($useIcons -and $script:VisualProductIcons.ContainsKey($product.Taste)) {
            $iconKey = $product.Taste.Trim([char[]]'[]')
            $iconRows = @(Format-DetailSprite -Original $script:VisualProductIcons[$product.Taste] -Detail $script:VisualDetail.Produkte[$iconKey] -Role 'Spieler' -Styled)
            $combined = @(for ($rowIndex = 0; $rowIndex -lt [Math]::Max($lines.Count,$iconRows.Count); $rowIndex++) {
                $pixelRow = if ($rowIndex -lt $iconRows.Count) { $iconRows[$rowIndex] + (' ' * [Math]::Max(0,8-(Get-CuiTextWidth $iconRows[$rowIndex]))) } else { '        ' }
                $textRow = if ($rowIndex -lt $lines.Count) { $lines[$rowIndex] } else { '' }
                ' ' + $pixelRow + ' ' + $textRow
            })
            $lines = $combined
        }
        [pscustomobject]@{ Key = $product.Taste.Trim([char[]]'[]'); Label = ($product.Artikel + ' | ' + $product.Preis); Lines = $lines }
    })
    Show-CuiCardGrid -Cards $cards -ColumnWidth $columnWidth -ColumnCount $columnCount -Compact:((Get-DisplayHeight) -lt 43) -Centered
}
function Show-WagonInventory([object[]]$Wagons) {
    if ($Wagons.Count -eq 0) { return }
    $width = Get-DisplayWidth
    $columnCount = [Math]::Min($Wagons.Count,[Math]::Max(1,[int][Math]::Floor(($width + 3) / 32)))
    $columnWidth = [int][Math]::Floor(($width - 3 * ($columnCount - 1)) / $columnCount)
    $wagonNumber = 0
    $cards = @(foreach ($wagon in $Wagons) {
        $wagonNumber++
        $visual = Get-WagonVisual $wagon
        $lines = @(foreach ($nameLine in @(Split-DisplayText -Text ('[{0}] {1}' -f $wagonNumber,(Get-WagonLabel $wagon)) -Width ($columnWidth - 4))) {
            Format-CuiAccent $nameLine 'Auswahl'
        })
        $lines += ''
        $lines += @(Format-VisualSprite $visual.Name $visual.Role -Styled -Mini:($columnWidth -lt 19))
        $lines += ''
        $lines += @(Split-DisplayText -Text ((Get-GameText 'DepotHub.Passagiere01') -f $wagon.Passengers,$wagon.Capacity) -Width ($columnWidth - 4))
        $lines += @(Split-DisplayText -Text ((Get-GameText 'DepotHub.WagenHp01') -f $wagon.HP,(Get-WagonMaximumHP $wagon)) -Width ($columnWidth - 4))
        [pscustomobject]@{ Lines = $lines }
    })
    Show-CuiCardGrid -Cards $cards -ColumnWidth $columnWidth -ColumnCount $columnCount -Compact:((Get-DisplayHeight) -lt 40)
}
