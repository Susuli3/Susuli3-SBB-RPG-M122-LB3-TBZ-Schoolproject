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
                if ($line.Length -le $MaxWidth) { $line } else { Split-DisplayText -Text $line -Width $MaxWidth }
            }
        }
        return
    }
    $leftLines = @(foreach ($line in $Left) {
        if ($line.Length -le $leftWidth) { $line } else { Split-DisplayText -Text $line -Width $leftWidth }
    })
    $rightLines = @(foreach ($line in $Right) {
        if ($line.Length -le $rightWidth) { $line } else { Split-DisplayText -Text $line -Width $rightWidth }
    })
    $rowCount = [Math]::Max($leftLines.Count, $rightLines.Count)
    for ($rowIndex = 0; $rowIndex -lt $rowCount; $rowIndex++) {
        $leftLine = if ($rowIndex -lt $leftLines.Count) { [string]$leftLines[$rowIndex] } else { '' }
        $rightLine = if ($rowIndex -lt $rightLines.Count) { [string]$rightLines[$rowIndex] } else { '' }
        ($leftLine.PadRight($leftWidth) + $gap + $rightLine).TrimEnd()
    }
}

# Optionen bleiben in ihrer Reihenfolge: links oben bis unten, dann rechts.
function Show-MenuGrid {
    param([System.Collections.IDictionary]$Options)
    $width = Get-DisplayWidth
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
