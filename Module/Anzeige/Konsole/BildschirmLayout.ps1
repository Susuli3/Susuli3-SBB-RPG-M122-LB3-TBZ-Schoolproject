#requires -Version 7.6
# Reine Formatierung: zwei beschriftete Bereiche ohne Tabellenoptik.
function Format-CuiColumns {
    param([string[]]$Left, [string[]]$Right, [int]$MaxWidth = 0, [int]$MinimumColumnWidth = 38)
    if ($MaxWidth -le 0) { $MaxWidth = Get-DisplayWidth }
    $gap = '    │    '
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

# Menükarten mit gemeinsamen Abständen. Die Tasten bleiben unverändert.
function Show-MenuGrid {
    param([System.Collections.IDictionary]$Options, [int]$MaxWidth = 0, [switch]$Centered)
    if ($MaxWidth -le 0) { $MaxWidth = Get-DisplayWidth }
    $columnCount = if ($MaxWidth -ge 138 -and $Options.Count -ge 6) { 3 } elseif ($MaxWidth -ge 68 -and $Options.Count -ge 4) { 2 } else { 1 }
    $columnWidth = [int][Math]::Floor(($MaxWidth - 3 * ($columnCount - 1)) / $columnCount)
    $cards = @(foreach ($key in $Options.Keys) {
        if (Test-KeyboardNavigation) {
            [pscustomobject]@{ Key = [string]$key; Label = [string]$Options[$key]; Lines = @(Split-DisplayText -Text $Options[$key] -Width ($columnWidth - 4) | ForEach-Object { '  ' + $_ }) }
            continue
        }
        $optionLines = @(Format-SimpleMenuOption -Key $key -Description $Options[$key] -MaxWidth ($columnWidth - 2) -Indent 1)
        $styledLines = @(foreach ($optionLine in $optionLines) {
            [regex]::Replace($optionLine, '\[[0-9A-Z]+\]', { param($keyMatch) Format-CuiAccent $keyMatch.Value 'Key' })
        })
        [pscustomobject]@{ Lines = $styledLines }
    })
    Show-CuiCardGrid -Cards $cards -ColumnWidth $columnWidth -ColumnCount $columnCount -Compact:((Get-DisplayHeight) -lt 38) -Centered:$Centered
}

# Reine Formatierung: jede Kartenzeile bleibt innerhalb ihrer Spalte.
function Format-CuiCardGrid {
    param([object[]]$Cards, [int]$ColumnWidth, [int]$ColumnCount, [switch]$Compact, [switch]$Centered, [int]$MaxWidth = 0)
    if ($MaxWidth -le 0) { $MaxWidth = Get-DisplayWidth }
    $innerWidth = [Math]::Max(1,$ColumnWidth - 2)
    for ($firstCard = 0; $firstCard -lt $Cards.Count; $firstCard += $ColumnCount) {
        $lastCard = [Math]::Min($Cards.Count - 1, $firstCard + $ColumnCount - 1)
        $group = @(foreach ($card in $Cards[$firstCard..$lastCard]) {
            $lines = @(foreach ($line in $card.Lines) {
                if ((Get-CuiTextWidth $line) -gt $innerWidth) {
                    Split-DisplayText -Text (Remove-CuiStyle $line) -Width $innerWidth
                } else { [string]$line }
            })
            [pscustomobject]@{ Lines = $lines }
        })
        $rowCount = 0
        foreach ($card in $group) { $rowCount = [Math]::Max($rowCount, @($card.Lines).Count) }
        $groupWidth = $group.Count * $ColumnWidth + 3 * ($group.Count - 1)
        $indent = if ($Centered) { ' ' * [Math]::Max(0,[int][Math]::Floor(($MaxWidth - $groupWidth) / 2)) } else { '' }

        $topColumns = @($group | ForEach-Object { Format-CuiBorderLine -InnerWidth $innerWidth -Position 'Top' -BorderRole 'Linie' })
        $indent + ($topColumns -join '   ')

        for ($rowIndex = 0; $rowIndex -lt $rowCount; $rowIndex++) {
            $columns = @(foreach ($card in $group) {
                if ($rowIndex -ge $card.Lines.Count) { Format-CuiBorderedPanelLine -Text '' -InnerWidth $innerWidth -BorderRole 'Linie' }
                else { Format-CuiBorderedPanelLine -Text ([string]$card.Lines[$rowIndex]) -InnerWidth $innerWidth -BorderRole 'Linie' }
            })
            $indent + ($columns -join '   ')
        }

        $bottomColumns = @($group | ForEach-Object { Format-CuiBorderLine -InnerWidth $innerWidth -Position 'Bottom' -BorderRole 'Linie' })
        $indent + ($bottomColumns -join '   ')
        if (-not $Compact) { '' }
    }
}

function Show-CuiCardGrid {
    param([object[]]$Cards, [int]$ColumnWidth, [int]$ColumnCount, [switch]$Compact, [switch]$Centered)
    if ($Cards.Count -eq 0) { return }
    for ($firstCard = 0; $firstCard -lt $Cards.Count; $firstCard += $ColumnCount) {
        $lastCard = [Math]::Min($Cards.Count - 1,$firstCard + $ColumnCount - 1)
        $group = @($Cards[$firstCard..$lastCard])
        $groupWidth = $group.Count * $ColumnWidth + 3 * ($group.Count - 1)
        $indent = if ($Centered) { [Math]::Max(0,[int][Math]::Floor(((Get-DisplayWidth) - $groupWidth) / 2)) } else { 0 }
        if (Test-KeyboardNavigation) {
            $top = -1
            try { $top = [Console]::CursorTop } catch { Write-Verbose $_.Exception.Message }
            for ($columnIndex = 0; $columnIndex -lt $group.Count; $columnIndex++) {
                $card = $group[$columnIndex]
                if ($card.PSObject.Properties['Key']) {
                    $left = (Get-CuiMargin) + $indent + $columnIndex * ($ColumnWidth + 3)
                    $cardHeight = (@($card.Lines).Count + 2)
                    Add-MenuEntry -Key $card.Key -Label $card.Label -Column $columnIndex -Row $script:MenuGroup -Left $left -Top $top -Width $ColumnWidth -Height $cardHeight
                }
            }
            $script:MenuGroup++
        }
        foreach ($line in @(Format-CuiCardGrid -Cards $group -ColumnWidth $ColumnWidth -ColumnCount $ColumnCount -Compact:$Compact -Centered:$Centered)) {
            Write-GameMessage $line
        }
    }
}

function Show-CenteredLine([string]$Text) {
    $indent = [Math]::Max(0,[int][Math]::Floor(((Get-DisplayWidth) - (Get-CuiTextWidth $Text)) / 2))
    Write-GameMessage ((' ' * $indent) + $Text)
}
