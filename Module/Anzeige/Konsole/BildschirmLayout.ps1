#requires -Version 7.6
# Reine Formatierung: zwei beschriftete Bereiche ohne Tabellenoptik.
function Format-CuiColumns {
    param([string[]]$Left, [string[]]$Right, [int]$MaxWidth = 0, [int]$MinimumColumnWidth = 38)
    if ($MaxWidth -le 0) { $MaxWidth = Get-DisplayWidth }
    $gap = '    |    '
    $leftWidth = [int][Math]::Floor(($MaxWidth - $gap.Length) / 2)
    $rightWidth = $MaxWidth - $gap.Length - $leftWidth
    if ($leftWidth -lt $MinimumColumnWidth -or $rightWidth -lt $MinimumColumnWidth) {
        foreach ($column in @($Left, $Right)) {
            foreach ($line in $column) {
                if ((Get-CuiTextWidth $line) -le $MaxWidth) { $line } else { Split-DisplayText -Text (Remove-CuiStyle $line) -Width $MaxWidth }
            }
        }
        return
    }
    $leftLines = @(foreach ($line in $Left) {
        if ((Get-CuiTextWidth $line) -le $leftWidth) { $line } else { Split-DisplayText -Text (Remove-CuiStyle $line) -Width $leftWidth }
    })
    $rightLines = @(foreach ($line in $Right) {
        if ((Get-CuiTextWidth $line) -le $rightWidth) { $line } else { Split-DisplayText -Text (Remove-CuiStyle $line) -Width $rightWidth }
    })
    $rowCount = [Math]::Max($leftLines.Count, $rightLines.Count)
    for ($rowIndex = 0; $rowIndex -lt $rowCount; $rowIndex++) {
        $leftLine = if ($rowIndex -lt $leftLines.Count) { [string]$leftLines[$rowIndex] } else { '' }
        $rightLine = if ($rowIndex -lt $rightLines.Count) { [string]$rightLines[$rowIndex] } else { '' }
        ($leftLine + (' ' * [Math]::Max(0, $leftWidth - (Get-CuiTextWidth $leftLine))) + $gap + $rightLine).TrimEnd()
    }
}

# Optionen bleiben in ihrer Reihenfolge: links oben bis unten, dann rechts.
function Show-MenuGrid {
    param([System.Collections.IDictionary]$Options)
    $width = Get-DisplayWidth
    if ($width -ge 150 -and $Options.Count -ge 6) {
        $columnCount = 3
        $columnWidth = [int][Math]::Floor(($width - 6) / $columnCount)
        $cards = @(foreach ($key in $Options.Keys) {
            $optionLines = @(Format-SimpleMenuOption -Key $key -Description $Options[$key] -MaxWidth $columnWidth -Indent 1)
            $styledLines = @(foreach ($optionLine in $optionLines) {
                [regex]::Replace($optionLine, '\[[0-9A-Z]+\]', { param($keyMatch) Format-CuiAccent $keyMatch.Value 'Key' })
            })
            [pscustomobject]@{ Lines = $styledLines }
        })
        Show-CuiCardGrid -Cards $cards -ColumnWidth $columnWidth -ColumnCount $columnCount -Compact
        return
    }
    $columnWidth = [int][Math]::Floor(($width - 9) / 2)
    if ($columnWidth -lt 38 -or $Options.Count -lt 4) {
        foreach ($key in $Options.Keys) { Show-MenuOption $key $Options[$key] }
        return
    }
    $middle = [int][Math]::Ceiling($Options.Count / 2.0)
    $keys = @($Options.Keys)
    $leftLines = @(for ($index = 0; $index -lt $middle; $index++) {
        Format-SimpleMenuOption -Key $keys[$index] -Description $Options[$keys[$index]] -MaxWidth $columnWidth -Indent 2
    })
    $rightLines = @(for ($index = $middle; $index -lt $keys.Count; $index++) {
        Format-SimpleMenuOption -Key $keys[$index] -Description $Options[$keys[$index]] -MaxWidth $columnWidth -Indent 2
    })
    foreach ($line in @(Format-CuiColumns -Left $leftLines -Right $rightLines -MaxWidth $width)) {
        if (Test-CuiAnsiSupport) {
            $line = [regex]::Replace($line, '\[[0-9A-Z]+\]', { param($keyMatch) Format-CuiAccent $keyMatch.Value 'Key' })
        }
        Say $line
    }
}

# Jede Karte enthält bereits umgebrochene Zeilen. ANSI zählt nicht zur Breite.
function Show-CuiCardGrid {
    param([object[]]$Cards, [int]$ColumnWidth, [int]$ColumnCount, [switch]$Compact)
    for ($firstCard = 0; $firstCard -lt $Cards.Count; $firstCard += $ColumnCount) {
        $lastCard = [Math]::Min($Cards.Count - 1, $firstCard + $ColumnCount - 1)
        $group = @($Cards[$firstCard..$lastCard])
        $rowCount = 0
        foreach ($card in $group) { $rowCount = [Math]::Max($rowCount, @($card.Lines).Count) }
        for ($rowIndex = 0; $rowIndex -lt $rowCount; $rowIndex++) {
            $columns = @(foreach ($card in $group) {
                $line = if ($rowIndex -lt $card.Lines.Count) { [string]$card.Lines[$rowIndex] } else { '' }
                $line + (' ' * [Math]::Max(0,$ColumnWidth - (Get-CuiTextWidth $line)))
            })
            Say (($columns -join '   ').TrimEnd())
        }
        if (-not $Compact) { Say '' }
    }
}
