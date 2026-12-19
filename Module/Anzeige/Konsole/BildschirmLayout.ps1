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
    $columnCount = Get-JrpgColumns 'Menue' $MaxWidth $Options.Count
    $columnWidth = [int][Math]::Floor(($MaxWidth - 3 * ($columnCount - 1)) / $columnCount)
    $cards = @(foreach ($key in $Options.Keys) {
        if (Test-KeyboardNavigation) {
            [pscustomobject]@{ Key = [string]$key; Label = [string]$Options[$key]; Lines = @(Split-DisplayText -Text $Options[$key] -Width ($columnWidth - 4)) }
            continue
        }
        $optionLines = @(Format-SimpleMenuOption -Key $key -Description $Options[$key] -MaxWidth ($columnWidth - 4) -Indent 1)
        $styledLines = @(foreach ($optionLine in $optionLines) {
            [regex]::Replace($optionLine, '\[[0-9A-Z]+\]', { param($keyMatch) Format-CuiAccent $keyMatch.Value 'Key' })
        })
        [pscustomobject]@{ Lines = $styledLines }
    })
    Show-CuiCardGrid -Cards $cards -ColumnWidth $columnWidth -ColumnCount $columnCount -Compact:((Get-DisplayHeight) -lt [int]$script:Grids['Menue'].compactBelow) -Centered:$Centered
}

# Inhalt zuerst auf die verfügbare Innenbreite umbrechen. Zwei Spalten sind
# für Rahmen, zwei für den Fokus reserviert; die Karten bleiben gleich breit.
function Format-CuiCardGrid {
    param([object[]]$Cards, [ValidateRange(5,10000)][int]$ColumnWidth, [ValidateRange(1,10000)][int]$ColumnCount, [switch]$Compact, [switch]$Centered, [int]$MaxWidth = 0, [int]$SelectedIndex = -1)
    if ($MaxWidth -le 0) { $MaxWidth = Get-DisplayWidth }
    $contentWidth = [Math]::Max(1,$ColumnWidth - 4)
    for ($firstCard = 0; $firstCard -lt $Cards.Count; $firstCard += $ColumnCount) {
        $lastCard = [Math]::Min($Cards.Count - 1,$firstCard + $ColumnCount - 1)
        $group = @(for ($cardIndex = $firstCard; $cardIndex -le $lastCard; $cardIndex++) {
            $lines = @(foreach ($line in $Cards[$cardIndex].Lines) {
                if ((Get-CuiTextWidth $line) -gt $contentWidth) {
                    Split-DisplayText -Text (Remove-CuiStyle $line) -Width $contentWidth
                } else { [string]$line }
            })
            [pscustomobject]@{ Lines = $lines; Selected = ($cardIndex -eq $SelectedIndex) }
        })
        $rowCount = 1
        foreach ($card in $group) { $rowCount = [Math]::Max($rowCount,$card.Lines.Count) }
        $groupWidth = $group.Count * $ColumnWidth + 3 * ($group.Count - 1)
        $indent = if ($Centered) { ' ' * [Math]::Max(0,[int][Math]::Floor(($MaxWidth - $groupWidth) / 2)) } else { '' }
        $columns = @(foreach ($card in $group) { Format-CuiBorderLine -Width $ColumnWidth -Selected $card.Selected })
        $indent + ($columns -join '   ')
        for ($rowIndex = 0; $rowIndex -lt $rowCount; $rowIndex++) {
            $columns = @(foreach ($card in $group) {
                $line = if ($rowIndex -lt $card.Lines.Count) { [string]$card.Lines[$rowIndex] } else { '' }
                Format-CuiBorderedPanelLine -Text $line -Width $ColumnWidth -Selected $card.Selected -First:($rowIndex -eq 0)
            })
            $indent + ($columns -join '   ')
        }
        $columns = @(foreach ($card in $group) { Format-CuiBorderLine -Width $ColumnWidth -Bottom -Selected $card.Selected })
        $indent + ($columns -join '   ')
        if (-not $Compact) { '' }
    }
}

# Vor dem Schreiben wird die Position jeder Kartengruppe registriert, damit der Fokus später die richtige Zeile neu zeichnet.
function Show-CuiCardGrid {
    param([object[]]$Cards, [int]$ColumnWidth, [int]$ColumnCount, [switch]$Compact, [switch]$Centered)
    if ($script:Prefs.Density -ne 'Automatisch') { $Compact = $script:Prefs.Density -eq 'Kompakt' }
    if ($script:Prefs.Align -eq 'Links') { $Centered = $false }
    if ($Cards.Count -eq 0) { return }
    for ($firstCard = 0; $firstCard -lt $Cards.Count; $firstCard += $ColumnCount) {
        $lastCard = [Math]::Min($Cards.Count - 1,$firstCard + $ColumnCount - 1)
        $group = @($Cards[$firstCard..$lastCard])
        $layout = [pscustomobject]@{
            Cards = $group; Width = $ColumnWidth; Columns = $ColumnCount
            Compact = [bool]$Compact; Centered = [bool]$Centered; MaxWidth = Get-DisplayWidth
        }
        $lines = @(Format-CuiCardGrid -Cards $group -ColumnWidth $ColumnWidth -ColumnCount $ColumnCount -Compact:$Compact -Centered:$Centered -MaxWidth $layout.MaxWidth)
        if (Test-KeyboardNavigation) {
            for ($columnIndex = 0; $columnIndex -lt $group.Count; $columnIndex++) {
                $card = $group[$columnIndex]
                if ($card.PSObject.Properties['Key']) {
                    Add-MenuEntry -Key $card.Key -Label $card.Label -Column $columnIndex -Row $script:MenuGroup -PageRow $script:MenuPageLines.Count -Layout $layout -Height ($lines.Count - [int](-not $Compact))
                }
            }
            $script:MenuGroup++
        }
        foreach ($line in $lines) { Write-GameMessage $line }
    }
}

function Show-CenteredLine([string]$Text) {
    $indent = [Math]::Max(0,[int][Math]::Floor(((Get-DisplayWidth) - (Get-CuiTextWidth $Text)) / 2))
    Write-GameMessage ((' ' * $indent) + $Text)
}
