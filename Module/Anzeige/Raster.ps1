#requires -Version 7.6
<#
Raster.ps1 - Gemeinsame Textausrichtung ohne Tabellenoptik.

Alle Funktionen berechnen die Abstaende aus den tatsaechlichen Inhalten.
Die Funktionen Format-* geben NUR Textzeilen zurueck und sind deshalb gut
zu testen. Show-* schreibt diese Zeilen danach in die Konsole.

Die bekannten Menues ([1] Artikel, Preis, Erklaerung) und Wagenzeilen
bleiben erhalten. Lange Beschreibungen werden vollstaendig umgebrochen.
#>

# Split-DisplayText: Zerlegt einen Text an Wortgrenzen in kurze Zeilen.
# Ein Wort, das allein schon zu lang ist, wird notfalls geteilt.
function Split-DisplayText {
    param(
        [AllowEmptyString()][string]$Text,
        [ValidateRange(1, 10000)][int]$Width
    )

    $remaining = $Text.Trim()
    $lines = @()

    if ($remaining.Length -eq 0) {
        return @('')
    }

    while ($remaining.Length -gt $Width) {
        $breakPosition = $remaining.LastIndexOf(' ', $Width)

        if ($breakPosition -le 0) {
            # Kein Leerzeichen vorhanden: langes Wort teilen.
            $breakPosition = $Width
        }

        $lines += $remaining.Substring(0, $breakPosition).TrimEnd()
        $remaining = $remaining.Substring($breakPosition).TrimStart()
    }

    if ($remaining.Length -gt 0) {
        $lines += $remaining
    }

    return $lines
}


# Format-InlineFields: Beschriftete Felder nebeneinander anzeigen.
# Passt ein weiteres Feld nicht mehr auf die Zeile, beginnt eine neue.
# Diese Funktion veraendert keine Spielwerte und fuegt keine Tabellenkoepfe hinzu.
function Format-InlineFields {
    param(
        [Parameter(Mandatory = $true)][string[]]$Fields,
        [int]$MaxWidth = 0,
        [int]$Indent = 4
    )

    if ($MaxWidth -le 0) {
        $MaxWidth = Get-DisplayWidth
    }

    $Indent = [Math]::Max(0, [Math]::Min($Indent, $MaxWidth - 2))
    $prefix = ' ' * $Indent
    $availableWidth = [Math]::Max(1, $MaxWidth - $Indent)
    $separator = '   |   '

    $lines = @()
    $current = ''

    foreach ($field in $Fields) {
        $value = ([string]$field).Replace("`r", ' ').Replace("`n", ' ')
        if ([string]::IsNullOrWhiteSpace($value)) {
            continue
        }

        # Felder bleiben ganze Einheiten, solange sie auf eine Zeile passen.
        if ($current.Length -gt 0) {
            $combined = $current + $separator + $value
            if ($combined.Length -le $availableWidth) {
                $current = $combined
                continue
            }

            $lines += $prefix + $current.TrimEnd()
            $current = ''
        }

        if ($value.Length -le $availableWidth) {
            $current = $value
            continue
        }

        # Nur einzelne ueberlange Felder muessen innerhalb des Felds umbrechen.
        $wrapped = @(Split-DisplayText -Text $value -Width $availableWidth)
        for ($partIndex = 0; $partIndex -lt ($wrapped.Count - 1); $partIndex++) {
            $lines += $prefix + $wrapped[$partIndex]
        }
        $current = [string]$wrapped[$wrapped.Count - 1]
    }

    if ($current.Length -gt 0) {
        $lines += $prefix + $current.TrimEnd()
    }

    return $lines
}


function Show-InlineFields {
    param(
        [Parameter(Mandatory = $true)][string[]]$Fields,
        [int]$MaxWidth = 0,
        [int]$Indent = 4
    )

    $lines = @(Format-InlineFields -Fields $Fields -MaxWidth $MaxWidth -Indent $Indent)
    foreach ($line in $lines) {
        Say $line
    }
}


# Format-MenuOptions: Ein einziges Layout fuer alle Depot-Kategorien.
# WidthOptions enthaelt ALLE Kategorien, damit alle Preis- und Textspalten
# exakt an derselben Position beginnen.
function Format-MenuOptions {
    param(
        [Parameter(Mandatory = $true)][object[]]$Options,
        [object[]]$WidthOptions = @(),
        [int]$MaxWidth = 0,
        [int]$Indent = 4
    )

    if ($MaxWidth -le 0) {
        $MaxWidth = Get-DisplayWidth
    }
    if (@($WidthOptions).Count -eq 0) {
        $WidthOptions = $Options
    }

    $Indent = [Math]::Max(0, [Math]::Min($Indent, $MaxWidth - 2))
    $padding = ' ' * $Indent
    $availableWidth = [Math]::Max(1, $MaxWidth - $Indent)

    $keyWidth = 0
    $articleWidth = 0
    $priceWidth = 0

    foreach ($option in $WidthOptions) {
        $keyWidth = [Math]::Max($keyWidth, ([string]$option.Taste).Length)
        $articleWidth = [Math]::Max($articleWidth, ([string]$option.Artikel).Length)
        $priceWidth = [Math]::Max($priceWidth, ([string]$option.Preis).Length)
    }

    $lines = @()

    foreach ($option in $Options) {
        $key = ([string]$option.Taste).PadRight($keyWidth)
        $article = ([string]$option.Artikel).PadRight($articleWidth)
        $price = ([string]$option.Preis).PadRight($priceWidth)
        $description = [string]$option.Wirkung

        $heading = $key + ' ' + $article + '  ' + $price
        $descriptionIndent = $Indent + $heading.Length + 2
        $descriptionWidth = $MaxWidth - $descriptionIndent

        if ($description.Length -eq 0) {
            $lines += $padding + $heading.TrimEnd()
            continue
        }

        if ($descriptionWidth -ge 24) {
            # Breites Fenster: Erklaerung rechts neben dem Preis.
            $wrapped = @(Split-DisplayText -Text $description -Width $descriptionWidth)
            $lines += $padding + $heading + '  ' + $wrapped[0]

            $continuationPadding = ' ' * $descriptionIndent
            for ($partIndex = 1; $partIndex -lt $wrapped.Count; $partIndex++) {
                $lines += $continuationPadding + $wrapped[$partIndex]
            }
        }
        else {
            # Schmales Fenster: Erklaerung unter dem Angebot statt Abschneiden.
            $wrappedHeading = @(Split-DisplayText -Text $heading.TrimEnd() -Width $availableWidth)
            foreach ($part in $wrappedHeading) {
                $lines += $padding + $part
            }

            $explanationIndent = [Math]::Min($Indent + 4, $MaxWidth - 2)
            $explanationWidth = [Math]::Max(1, $MaxWidth - $explanationIndent)
            $explanationPadding = ' ' * $explanationIndent
            $wrappedDescription = @(Split-DisplayText -Text $description -Width $explanationWidth)

            foreach ($part in $wrappedDescription) {
                $lines += $explanationPadding + $part
            }
        }
    }

    return $lines
}


function Show-MenuOptions {
    param(
        [Parameter(Mandatory = $true)][object[]]$Options,
        [object[]]$WidthOptions = @(),
        [int]$MaxWidth = 0,
        [int]$Indent = 4
    )

    $lines = @(Format-MenuOptions -Options $Options -WidthOptions $WidthOptions -MaxWidth $MaxWidth -Indent $Indent)
    foreach ($line in $lines) {
        Say $line
    }
}


# Format-WagonRows: Gleiche Spalten fuer ALLE Wagen eines Zuges.
# Im schmalen Fenster erhalten alle Wagen dieselbe mehrzeilige Darstellung.
function Format-WagonRows {
    param(
        [Parameter(Mandatory = $true)][object[]]$Rows,
        [int]$MaxWidth = 0,
        [int]$Indent = 4
    )

    if ($MaxWidth -le 0) {
        $MaxWidth = Get-DisplayWidth
    }

    $Indent = [Math]::Max(0, [Math]::Min($Indent, $MaxWidth - 2))
    $padding = ' ' * $Indent
    $availableWidth = [Math]::Max(1, $MaxWidth - $Indent)
    $separator = '   |   '

    $numberWidth = 1
    $nameWidth = 0
    $passengerWidth = 0
    $statusWidth = 0

    foreach ($row in $Rows) {
        $numberWidth = [Math]::Max($numberWidth, ([string]$row.Number).Length)
        $nameWidth = [Math]::Max($nameWidth, ([string]$row.Name).Length)
        $passengerWidth = [Math]::Max($passengerWidth, ([string]$row.Passengers).Length)
        $statusWidth = [Math]::Max($statusWidth, ([string]$row.Status).Length)
    }

    $firstWidth = ((Get-GameText 'Raster.Wagen01') -f ('0' * $numberWidth), '').Length + $nameWidth
    $secondWidth = (Get-GameText 'Raster.PassagierePraefix').Length + $passengerWidth
    $fullRowWidth = $firstWidth + $separator.Length + $secondWidth + $separator.Length + $statusWidth
    $wideLayout = ($fullRowWidth -le $availableWidth)
    $lines = @()

    foreach ($row in $Rows) {
        $number = ([string]$row.Number).PadLeft($numberWidth)
        $name = [string]$row.Name
        $passengers = [string]$row.Passengers
        $status = [string]$row.Status
        $repair = [string]$row.Repair

        if ($wideLayout) {
            $wagonCell = ((Get-GameText 'Raster.Wagen01') -f $number, $name.PadRight($nameWidth))
            $passengerCell = ((Get-GameText 'Raster.PassagierePraefix') + $passengers.PadRight($passengerWidth))
            $lines += $padding + $wagonCell + $separator + $passengerCell + $separator + $status
        }
        else {
            # Alle Wagen benutzen dieselbe schmale Form (kein Spaltenspringen).
            $wagonLine = (Get-GameText 'Raster.Wagen01') -f $number, $name
            $passengerLine = (Get-GameText 'Raster.PassagierePraefix') + $passengers
            $statusLine = (Get-GameText 'Raster.Status') + $status

            $lines += @(Format-InlineFields -Fields @($wagonLine) -MaxWidth $MaxWidth -Indent $Indent)
            $lines += @(Format-InlineFields -Fields @($passengerLine) -MaxWidth $MaxWidth -Indent ($Indent + 4))
            $lines += @(Format-InlineFields -Fields @($statusLine) -MaxWidth $MaxWidth -Indent ($Indent + 4))
        }

        if (-not [string]::IsNullOrWhiteSpace($repair)) {
            # Reparaturfortschritt bleibt beim betroffenen Wagen sichtbar.
            $lines += @(Format-InlineFields -Fields @($repair) -MaxWidth $MaxWidth -Indent ($Indent + 4))
        }
    }

    return $lines
}


# Show-WrappedMessage: Ereignisse duerfen lang sein; nichts wird abgeschnitten.
function Show-WrappedMessage {
    param(
        [AllowEmptyString()][string]$Message,
        [int]$MaxWidth = 0,
        [int]$Indent = 4,
        [string]$Prefix = '- '
    )

    if ($MaxWidth -le 0) {
        $MaxWidth = Get-DisplayWidth
    }

    $firstPrefix = (' ' * $Indent) + $Prefix
    $followPrefix = ' ' * $firstPrefix.Length
    $available = [Math]::Max(1, $MaxWidth - $firstPrefix.Length)
    $parts = @(Split-DisplayText -Text $Message -Width $available)

    for ($partIndex = 0; $partIndex -lt $parts.Count; $partIndex++) {
        if ($partIndex -eq 0) {
            Say ($firstPrefix + $parts[$partIndex])
        }
        else {
            Say ($followPrefix + $parts[$partIndex])
        }
    }
}


# Format-SimpleMenuOption: Auch einzelne [Taste]-Menues (Hauptmenue,
# Kampf, Savefile-Wahl) werden umgebrochen statt am Bildschirmrand abgeschnitten.
function Format-SimpleMenuOption {
    param(
        [string]$Key,
        [string]$Description,
        [int]$MaxWidth = 0,
        [int]$Indent = 4
    )

    if ($MaxWidth -le 0) {
        $MaxWidth = Get-DisplayWidth
    }

    $Indent = [Math]::Max(0, [Math]::Min($Indent, $MaxWidth - 2))
    $prefix = (' ' * $Indent) + '[' + $Key + '] '
    $availableWidth = $MaxWidth - $prefix.Length
    $lines = @()

    if ($availableWidth -lt 12) {
        # Bei besonders schmalem Fenster steht der Text unter der Taste.
        $lines += $prefix.TrimEnd()
        $descriptionIndent = [Math]::Min($Indent + 4, $MaxWidth - 2)
        $availableWidth = [Math]::Max(1, $MaxWidth - $descriptionIndent)
        $continuation = ' ' * $descriptionIndent

        foreach ($part in @(Split-DisplayText -Text $Description -Width $availableWidth)) {
            $lines += $continuation + $part
        }
    }
    else {
        $wrapped = @(Split-DisplayText -Text $Description -Width $availableWidth)
        $lines += $prefix + $wrapped[0]
        $continuation = ' ' * $prefix.Length

        for ($partIndex = 1; $partIndex -lt $wrapped.Count; $partIndex++) {
            $lines += $continuation + $wrapped[$partIndex]
        }
    }

    return $lines
}
