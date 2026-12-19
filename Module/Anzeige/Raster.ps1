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

# Berechnet einmal die gemeinsamen Spaltenbreiten fuer [Taste], Artikel und Preis.
# Es wird KEINE Tabelle gezeichnet: Jede Zeile sieht wie das Original-Menue aus.
# Die WidthOptions koennen Angebote mehrerer Depot-Abschnitte enthalten.
function Format-MenuOptions {
    param(
        [Parameter(Mandatory = $true)][object[]]$Options,
        [object[]]$WidthOptions = @(),
        [int]$MaxWidth = 0,
        [int]$Indent = 4
    )

    if ($MaxWidth -le 0) { $MaxWidth = Get-DisplayWidth }
    if ($WidthOptions.Count -eq 0) { $WidthOptions = $Options }

    $nameWidth = 0
    $priceWidth = 0
    foreach ($option in $WidthOptions) {
        $nameWidth = [Math]::Max($nameWidth, ([string]$option.Artikel).Length)
        $priceWidth = [Math]::Max($priceWidth, ([string]$option.Preis).Length)
    }

    $padding = ' ' * $Indent
    $contentWidth = [Math]::Max(1, $MaxWidth - $Indent)

    foreach ($option in $Options) {
        $name = [string]$option.Artikel
        $price = [string]$option.Preis
        $description = [string]$option.Wirkung

        $heading = [string]$option.Taste + ' ' +
            $name.PadRight($nameWidth) + '  ' +
            $price.PadRight($priceWidth)

        $descriptionOffset = $heading.Length + 2
        $descriptionWidth = $contentWidth - $descriptionOffset

        if ($descriptionWidth -ge 18) {
            # Genuegend Platz: Erklaerung steht neben dem Preis.
            $parts = @(Split-DisplayText -Text $description -Width $descriptionWidth)
            Write-Output ($padding + $heading + '  ' + $parts[0])

            for ($index = 1; $index -lt $parts.Count; $index++) {
                Write-Output ($padding + (' ' * $descriptionOffset) + $parts[$index])
            }
        }
        else {
            # Enges Terminal: Preis und Beschreibung werden untereinander gezeigt.
            # Es geht kein Wort verloren und es entstehen keine ueberlangen Zeilen.
            foreach ($part in @(Split-DisplayText -Text $heading -Width $contentWidth)) {
                Write-Output ($padding + $part)
            }

            $continuationIndent = $Indent + 4
            $continuationPadding = ' ' * $continuationIndent
            $descriptionWidth = [Math]::Max(1, $MaxWidth - $continuationIndent)
            foreach ($part in @(Split-DisplayText -Text $description -Width $descriptionWidth)) {
                Write-Output ($continuationPadding + $part)
            }
        }
    }
}

function Show-MenuOptions {
    param(
        [Parameter(Mandatory = $true)][object[]]$Options,
        [object[]]$WidthOptions = @(),
        [int]$MaxWidth = 0,
        [int]$Indent = 4
    )

    foreach ($line in @(Format-MenuOptions -Options $Options -WidthOptions $WidthOptions -MaxWidth $MaxWidth -Indent $Indent)) {
        Say $line
    }
}
