#requires -Version 5.1
<#
Raster.ps1 - Gemeinsame Spalten- und Tabellenformatierung.

Alle Ansichten benutzen dieselben Regeln fuer Spaltenabstaende.
Die Spaltenbreiten werden aus Ueberschriften und aktuellen Werten berechnet.
Lange Texte in der letzten Spalte umbrechen wir ohne Informationsverlust.
Wenn eine Tabelle nicht sinnvoll in das Fenster passt, stellen wir jeden
Datensatz untereinander dar. Es werden keine Werte abgeschnitten.

Diese Datei wird intern von Anzeige.psm1 geladen.
#>

# Get-GridCellText: Liest ein Feld aus einem Datensatz und liefert Anzeigetext.
# Die Spielobjekte werden dadurch nicht veraendert.
function Get-GridCellText($Row, [string]$Column) {
    if ($null -eq $Row) { return '' }

    $value = $null
    if ($Row -is [System.Collections.IDictionary]) {
        $value = $Row[$Column]
    }
    else {
        $property = $Row.PSObject.Properties[$Column]
        if ($null -ne $property) { $value = $property.Value }
    }

    if ($null -eq $value) { return '' }
    return ([string]$value).Replace("`r", ' ').Replace("`n", ' ')
}


# Split-GridText: Teilt lange Texte bevorzugt an Wortgrenzen.
# Auch sehr lange Woerter ohne Leerzeichen werden vollstaendig ausgegeben.
function Split-GridText([string]$Text, [int]$MaximumLength) {
    if ($MaximumLength -lt 1) { throw 'Spaltenbreite muss positiv sein.' }

    $remaining = $Text.Trim()
    while ($remaining.Length -gt $MaximumLength) {
        $breakPosition = $remaining.LastIndexOf(' ', $MaximumLength)
        if ($breakPosition -lt 1) { $breakPosition = $MaximumLength }

        $part = $remaining.Substring(0, $breakPosition).TrimEnd()
        Write-Output $part
        $remaining = $remaining.Substring($breakPosition).TrimStart()
    }
    Write-Output $remaining
}


# Format-Grid: Gibt Textzeilen zurueck, ohne selbst etwas auf den Bildschirm
# zu schreiben. Dadurch ist die Formatierung auch im Selbsttest pruefbar.
#
# Rows besteht aus Objekten mit denselben Eigenschaftsnamen wie Columns:
#   $rows = @([pscustomobject]@{ Wagen = 1; Typ = 'Restaurant' })
#   Format-Grid -Columns @('Wagen', 'Typ') -Rows $rows
#
# MaxWidth kann fuer Tests explizit angegeben werden. Ohne Angabe verwenden
# wir die aktuelle Fensterbreite oder als Ersatz 80 Zeichen.
function Format-Grid {
    param(
        [Parameter(Mandatory = $true)][string[]]$Columns,
        [Parameter(Mandatory = $true)][object[]]$Rows,
        [int]$MaxWidth = 0,
        [int]$Indent = 4
    )

    if ($Columns.Count -eq 0) { return }
    if ($Indent -lt 0) { throw 'Einrueckung darf nicht negativ sein.' }

    if ($MaxWidth -le 0) {
        $MaxWidth = Get-DisplayWidth
    }

    $padding = ' ' * $Indent
    $availableWidth = [Math]::Max(15, $MaxWidth - $Indent - 1)
    $separator = ' | '
    $lastIndex = $Columns.Count - 1

    # Die Werte der ersten Spalten bleiben immer vollstaendig sichtbar.
    # Nur die letzte Spalte darf, falls notwendig, umgebrochen werden.
    $widths = @()
    for ($columnIndex = 0; $columnIndex -lt $Columns.Count; $columnIndex++) {
        $columnName = $Columns[$columnIndex]
        $columnWidth = $columnName.Length
        foreach ($row in $Rows) {
            $text = Get-GridCellText $row $columnName
            $columnWidth = [Math]::Max($columnWidth, $text.Length)
        }
        $widths += $columnWidth
    }

    $normalWidth = ($widths | Measure-Object -Sum).Sum +
        ($separator.Length * $lastIndex)

    if ($normalWidth -gt $availableWidth) {
        $prefixWidth = $separator.Length * $lastIndex
        for ($columnIndex = 0; $columnIndex -lt $lastIndex; $columnIndex++) {
            $prefixWidth += $widths[$columnIndex]
        }

        $remainingWidth = $availableWidth - $prefixWidth
        $minimumLastWidth = [Math]::Max(10, $Columns[$lastIndex].Length)
        if ($remainingWidth -ge $minimumLastWidth) {
            $widths[$lastIndex] = [Math]::Min($widths[$lastIndex], $remainingWidth)
        }
        else {
            # Kleine Fenster: senkrechte Tabelle statt abgeschnittener Spalten.
            foreach ($row in $Rows) {
                foreach ($columnName in $Columns) {
                    $prefix = $padding + $columnName + ': '
                    $text = Get-GridCellText $row $columnName
                    $textWidth = [Math]::Max(1, $MaxWidth - $prefix.Length - 1)
                    $parts = @(Split-GridText $text $textWidth)
                    Write-Output ($prefix + $parts[0])
                    for ($partIndex = 1; $partIndex -lt $parts.Count; $partIndex++) {
                        Write-Output ((' ' * $prefix.Length) + $parts[$partIndex])
                    }
                }
                Write-Output ''
            }
            return
        }
    }

    # Kopfzeile und Trenner teilen sich dieselben Spaltenbreiten wie Daten.
    $headingCells = @()
    for ($columnIndex = 0; $columnIndex -lt $Columns.Count; $columnIndex++) {
        $headingCells += $Columns[$columnIndex].PadRight($widths[$columnIndex])
    }
    $heading = ($headingCells -join $separator).TrimEnd()
    Write-Output ($padding + $heading)
    Write-Output ($padding + ('-' * $heading.Length))

    foreach ($row in $Rows) {
        $lastText = Get-GridCellText $row $Columns[$lastIndex]
        $lastParts = @(Split-GridText $lastText $widths[$lastIndex])

        for ($partIndex = 0; $partIndex -lt $lastParts.Count; $partIndex++) {
            $cells = @()
            for ($columnIndex = 0; $columnIndex -lt $lastIndex; $columnIndex++) {
                $value = ''
                if ($partIndex -eq 0) {
                    $value = Get-GridCellText $row $Columns[$columnIndex]
                }
                $cells += $value.PadRight($widths[$columnIndex])
            }
            $cells += $lastParts[$partIndex]
            Write-Output ($padding + (($cells -join $separator).TrimEnd()))
        }
    }
}


# Show-Grid: Gemeinsame Anzeige fuer Depot, Wagen, Status und Inventar.
function Show-Grid {
    param(
        [Parameter(Mandatory = $true)][string[]]$Columns,
        [Parameter(Mandatory = $true)][object[]]$Rows,
        [int]$MaxWidth = 0,
        [int]$Indent = 4
    )

    foreach ($line in @(Format-Grid -Columns $Columns -Rows $Rows -MaxWidth $MaxWidth -Indent $Indent)) {
        Say $line
    }
}
