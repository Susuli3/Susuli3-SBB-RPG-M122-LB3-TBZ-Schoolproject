#requires -Version 5.1
<#
Raster.ps1 - Dynamische Ausrichtung ohne Tabellen.

Die bekannten [Taste]-Menues und beschrifteten Statuszeilen bleiben erhalten.
Nur Abstaende werden aus den aktuellen Inhalten berechnet. Lange Texte
werden umgebrochen und nicht gekuerzt.
#>

function Split-DisplayText {
    param([AllowEmptyString()][string]$Text, [ValidateRange(1,10000)][int]$Width)
    $remaining = $Text.Trim()
    if ($remaining.Length -eq 0) { Write-Output ''; return }
    while ($remaining.Length -gt $Width) {
        $cut = $remaining.LastIndexOf(' ', $Width)
        if ($cut -lt 1) { $cut = $Width }
        Write-Output $remaining.Substring(0, $cut).TrimEnd()
        $remaining = $remaining.Substring($cut).TrimStart()
    }
    Write-Output $remaining
}

function Format-InlineFields {
    param([Parameter(Mandatory=$true)][string[]]$Fields, [int]$MaxWidth = 0, [int]$Indent = 4)
    if ($MaxWidth -le 0) { $MaxWidth = Get-DisplayWidth }
    $padding = ' ' * $Indent
    $available = [Math]::Max(1, $MaxWidth - $Indent)
    $separator = '   |   '
    $line = ''
    foreach ($field in $Fields) {
        $value = ([string]$field).Replace("`r", ' ').Replace("`n", ' ')
        if ([string]::IsNullOrWhiteSpace($value)) { continue }
        if ($line.Length -gt 0 -and ($line.Length + $separator.Length + $value.Length) -le $available) {
            $line += $separator + $value
            continue
        }
        if ($line.Length -gt 0) { Write-Output ($padding + $line); $line = '' }
        if ($value.Length -le $available) { $line = $value }
        else {
            $parts = @(Split-DisplayText $value $available)
            for ($i = 0; $i -lt $parts.Count - 1; $i++) { Write-Output ($padding + $parts[$i]) }
            $line = $parts[-1]
        }
    }
    if ($line.Length -gt 0) { Write-Output ($padding + $line) }
}

function Show-InlineFields {
    param([Parameter(Mandatory=$true)][string[]]$Fields, [int]$MaxWidth = 0, [int]$Indent = 4)
    foreach ($line in @(Format-InlineFields -Fields $Fields -MaxWidth $MaxWidth -Indent $Indent)) { Say $line }
}

function Format-MenuOptions {
    param([Parameter(Mandatory=$true)][object[]]$Options, [object[]]$WidthOptions = @(),
          [int]$MaxWidth = 0, [int]$Indent = 4)
    if ($MaxWidth -le 0) { $MaxWidth = Get-DisplayWidth }
    if ($WidthOptions.Count -eq 0) { $WidthOptions = $Options }
    $nameWidth = 0
    $priceWidth = 0
    foreach ($option in $WidthOptions) {
        $nameWidth = [Math]::Max($nameWidth, ([string]$option.Artikel).Length)
        $priceWidth = [Math]::Max($priceWidth, ([string]$option.Preis).Length)
    }
    $padding = ' ' * $Indent
    $available = [Math]::Max(1, $MaxWidth - $Indent)
    foreach ($option in $Options) {
        $heading = ([string]$option.Taste) + ' ' +
            ([string]$option.Artikel).PadRight($nameWidth) + '  ' +
            ([string]$option.Preis).PadRight($priceWidth)
        $description = [string]$option.Wirkung
        $offset = $heading.Length + 2
        $descriptionWidth = $available - $offset
        if ($descriptionWidth -ge 18) {
            $parts = @(Split-DisplayText $description $descriptionWidth)
            Write-Output ($padding + $heading + '  ' + $parts[0])
            for ($i = 1; $i -lt $parts.Count; $i++) {
                Write-Output ($padding + (' ' * $offset) + $parts[$i])
            }
        }
        else {
            foreach ($line in @(Split-DisplayText $heading $available)) { Write-Output ($padding + $line) }
            $descriptionPadding = $Indent + 4
            foreach ($line in @(Split-DisplayText $description ([Math]::Max(1,$MaxWidth-$descriptionPadding)))) {
                Write-Output ((' ' * $descriptionPadding) + $line)
            }
        }
    }
}

function Show-MenuOptions {
    param([Parameter(Mandatory=$true)][object[]]$Options, [object[]]$WidthOptions = @(),
          [int]$MaxWidth = 0, [int]$Indent = 4)
    foreach ($line in @(Format-MenuOptions -Options $Options -WidthOptions $WidthOptions -MaxWidth $MaxWidth -Indent $Indent)) { Say $line }
}
