#requires -Version 5.1
<#
Raster.ps1 - Gemeinsame Textausrichtung fuer die Konsole.

Keine Tabellenkoepfe und kein neues Menue-Design: Ausrichtungsabstaende
werden aus den sichtbaren Werten berechnet. Lange Texte bleiben erhalten.
Format-... gibt Textzeilen zurueck; Show-... zeigt diese an.

MaxWidth kann in Tests vorgegeben werden. Ohne Angabe wird die
aktuelle Breite des Konsolenfensters verwendet.
#>

# Zerlegt einen Text in Zeilen mit hoechstens Width Zeichen.
# Wenn moeglich, wird zwischen ganzen Woertern getrennt.
function Split-DisplayText {
    param(
        [AllowEmptyString()][string]$Text = '',
        [ValidateRange(1,10000)][int]$Width
    )

    $remaining = $Text.Trim()

    if ($remaining.Length -eq 0) {
        Write-Output ''
        return
    }

    while ($remaining.Length -gt $Width) {
        # Der letzte Abstand innerhalb der verfuegbaren Breite.
        $cut = $remaining.LastIndexOf(' ', $Width)

        if ($cut -lt 1) {
            # Auch eine einzelne lange Zeichenfolge muss angezeigt werden.
            $cut = $Width
        }

        Write-Output $remaining.Substring(0, $cut).TrimEnd()
        $remaining = $remaining.Substring($cut).TrimStart()
    }

    if ($remaining.Length -gt 0) {
        Write-Output $remaining
    }
}


# Stellt beschriftete Felder mit Trennern dar, ohne feste Feldpositionen.
# Felder bleiben ganz, wenn sie auf die naechste Zeile verschoben werden.
function Format-InlineFields {
    param(
        [Parameter(Mandatory=$true)][string[]]$Fields,
        [int]$MaxWidth = 0,
        [int]$Indent = 4
    )

    if ($MaxWidth -le 0) { $MaxWidth = Get-DisplayWidth }

    $prefix = ' ' * $Indent
    $available = [Math]::Max(1, $MaxWidth - $Indent)
    $separator = '   |   '
    $currentLine = ''

    foreach ($field in $Fields) {
        $value = ([string]$field).Replace("`r", ' ').Replace("`n", ' ')

        if ([string]::IsNullOrWhiteSpace($value)) { continue }

        if ($currentLine.Length -gt 0) {
            if (($currentLine.Length + $separator.Length + $value.Length) -le $available) {
                $currentLine += $separator + $value
                continue
            }

            # Das neue Feld passt nicht mehr auf die aktuelle Zeile.
            Write-Output ($prefix + $currentLine)
            $currentLine = ''
        }

        if ($value.Length -le $available) {
            $currentLine = $value
            continue
        }

        # Extrem lange Einzelfelder: vollstaendig, auf mehreren Zeilen.
        foreach ($piece in @(Split-DisplayText -Text $value -Width $available)) {
            Write-Output ($prefix + $piece)
        }
    }

    if ($currentLine.Length -gt 0) {
        Write-Output ($prefix + $currentLine)
    }
}


function Show-InlineFields {
    param(
        [Parameter(Mandatory=$true)][string[]]$Fields,
        [int]$MaxWidth = 0,
        [int]$Indent = 4
    )

    foreach ($line in @(Format-InlineFields -Fields $Fields -MaxWidth $MaxWidth -Indent $Indent)) {
        Say $line
    }
}


# Formatiert mehrere zusammengehoerige Zeilen mit denselben Spaltenbreiten.
# Zum Beispiel: Wagenbezeichnung | Passagiere | Status.
# Die Felder werden NICHT als Tabelle mit Ueberschriften dargestellt.
function Format-AlignedRows {
    param(
        [Parameter(Mandatory=$true)][object[]]$Rows,
        [int]$MaxWidth = 0,
        [int]$Indent = 4
    )

    if ($MaxWidth -le 0) { $MaxWidth = Get-DisplayWidth }

    $prefix = ' ' * $Indent
    $available = [Math]::Max(1, $MaxWidth - $Indent)
    $separator = '   |   '

    # Aus ALLEN Zeilen die maximale Breite jeder Spalte bestimmen.
    $columnWidths = @()
    foreach ($row in $Rows) {
        $cells = @($row.Fields)
        for ($index = 0; $index -lt $cells.Count; $index++) {
            if ($index -ge $columnWidths.Count) {
                $columnWidths += 0
            }
            $columnWidths[$index] = [Math]::Max(
                [int]$columnWidths[$index], ([string]$cells[$index]).Length
            )
        }
    }

    if ($columnWidths.Count -eq 0) { return }

    $totalWidth = ($columnWidths | Measure-Object -Sum).Sum +
        ($separator.Length * ($columnWidths.Count - 1))

    if ($totalWidth -le $available) {
        # Breites Fenster: alle Wagen haben exakt die gleichen Feldpositionen.
        foreach ($row in $Rows) {
            $cells = @($row.Fields)
            $parts = @()

            for ($index = 0; $index -lt $columnWidths.Count; $index++) {
                $value = ''
                if ($index -lt $cells.Count) {
                    $value = [string]$cells[$index]
                }

                if ($index -lt $columnWidths.Count - 1) {
                    $value = $value.PadRight([int]$columnWidths[$index])
                }
                $parts += $value
            }

            Write-Output ($prefix + ($parts -join $separator).TrimEnd())
        }
        return
    }

    # Schmales Fenster: JEDER Wagen wird auf die gleiche Weise zweizeilig
    # oder mehrzeilig angezeigt. Keine Zeile wird abgeschnitten.
    foreach ($row in $Rows) {
        $cells = @($row.Fields)
        if ($cells.Count -eq 0) { continue }

        foreach ($piece in @(Split-DisplayText -Text ([string]$cells[0]) -Width $available)) {
            Write-Output ($prefix + $piece)
        }

        if ($cells.Count -gt 1) {
            $remainingCells = @($cells[1..($cells.Count - 1)])
            foreach ($line in @(Format-InlineFields -Fields $remainingCells -MaxWidth $MaxWidth -Indent ($Indent + 4))) {
                Write-Output $line
            }
        }
    }
}


# Ausgabe von Depot-Auswahlen mit global identischen Positionen fuer
# Taste, Artikel, Preis und Erklaerung. Beschreibungen bleiben vollstaendig.
function Format-MenuOptions {
    param(
        [Parameter(Mandatory=$true)][object[]]$Options,
        [object[]]$WidthOptions = @(),
        [int]$MaxWidth = 0,
        [int]$Indent = 4
    )

    if ($MaxWidth -le 0) { $MaxWidth = Get-DisplayWidth }
    if ($WidthOptions.Count -eq 0) { $WidthOptions = $Options }

    $nameWidth = 0
    $priceWidth = 0

    # Auch Artikel aus anderen Kategorien werden ausgemessen.
    foreach ($option in $WidthOptions) {
        $nameWidth = [Math]::Max($nameWidth, ([string]$option.Artikel).Length)
        $priceWidth = [Math]::Max($priceWidth, ([string]$option.Preis).Length)
    }

    $prefix = ' ' * $Indent
    $available = [Math]::Max(1, $MaxWidth - $Indent)

    foreach ($option in $Options) {
        $heading = ([string]$option.Taste) + ' ' +
            ([string]$option.Artikel).PadRight($nameWidth) + '  ' +
            ([string]$option.Preis).PadRight($priceWidth)

        $description = [string]$option.Wirkung
        if ([string]::IsNullOrWhiteSpace($description)) {
            foreach ($piece in @(Split-DisplayText -Text $heading.TrimEnd() -Width $available)) {
                Write-Output ($prefix + $piece)
            }
            continue
        }

        $descriptionStart = $heading.Length + 2
        $descriptionWidth = $available - $descriptionStart

        if ($descriptionWidth -ge 18) {
            # Gewohnte [Taste] Artikel Preis Beschreibung-Ansicht.
            $wrapped = @(Split-DisplayText -Text $description -Width $descriptionWidth)
            Write-Output ($prefix + $heading + '  ' + $wrapped[0])

            for ($index = 1; $index -lt $wrapped.Count; $index++) {
                Write-Output ($prefix + (' ' * $descriptionStart) + $wrapped[$index])
            }
        }
        else {
            # Sehr schmal: den kompletten Namen/Preis beibehalten,
            # Beschreibung erst in der Folgezeile zeigen.
            foreach ($piece in @(Split-DisplayText -Text $heading.TrimEnd() -Width $available)) {
                Write-Output ($prefix + $piece)
            }

            $descriptionIndent = $Indent + 4
            $descriptionAvailable = [Math]::Max(1, $MaxWidth - $descriptionIndent)

            foreach ($piece in @(Split-DisplayText -Text $description -Width $descriptionAvailable)) {
                Write-Output ((' ' * $descriptionIndent) + $piece)
            }
        }
    }
}


function Show-MenuOptions {
    param(
        [Parameter(Mandatory=$true)][object[]]$Options,
        [object[]]$WidthOptions = @(),
        [int]$MaxWidth = 0,
        [int]$Indent = 4
    )

    foreach ($line in @(Format-MenuOptions -Options $Options -WidthOptions $WidthOptions -MaxWidth $MaxWidth -Indent $Indent)) {
        Say $line
    }
}
