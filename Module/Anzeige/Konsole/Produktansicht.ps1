#requires -Version 7.6
# Produktkarten sind Anzeigeobjekte, keine Kaufaktionen.
function Show-WagonCatalogue {
    param([object[]]$Products)
    $width = Get-DisplayWidth
    $columnCount = [Math]::Min($Products.Count, [Math]::Max(1,[int][Math]::Floor(($width + 3) / 35)))
    if ($columnCount -eq 0) { return }
    $columnWidth = [int][Math]::Floor(($width - 3 * ($columnCount - 1)) / $columnCount)
    $cards = @(foreach ($product in $Products) {
        $visual = Get-WagonVisual ([pscustomobject]@{ Kind = $product.Kind; Decks = 1; Derailed = $false })
        $lines = @(foreach ($heading in @(Split-DisplayText -Text ($product.Taste + ' ' + $product.Artikel) -Width $columnWidth)) {
            Format-CuiAccent $heading 'Auswahl'
        })
        if ((Get-DisplayHeight) -ge 23 -and $columnCount -ge 2) { $lines += @(Format-VisualSprite $visual.Name $visual.Role -Styled -Mini:((Get-DisplayHeight) -lt 34)) }
        $priceRole = if ($product.CanBuy) { 'Gesundheit' } else { 'Warnung' }
        foreach ($priceLine in @(Split-DisplayText -Text ($product.Preis + ' | ' + $product.Availability) -Width $columnWidth)) {
            $lines += Format-CuiAccent $priceLine $priceRole
        }
        $lines += @(Split-DisplayText -Text $product.Wirkung -Width $columnWidth)
        [pscustomobject]@{ Lines = $lines }
    })
    Show-CuiCardGrid -Cards $cards -ColumnWidth $columnWidth -ColumnCount $columnCount
}
