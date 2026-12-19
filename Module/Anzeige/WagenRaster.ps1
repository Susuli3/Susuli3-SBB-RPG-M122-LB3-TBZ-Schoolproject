#requires -Version 7.6
# Wagenraster: spalten- und fensterbreitenabhängige Formatierung.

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
            $rowText = $padding + $wagonCell + $separator + $passengerCell + $separator + $status
            if (-not [string]::IsNullOrWhiteSpace($repair) -and ($rowText.Length + $separator.Length + $repair.Length) -le $MaxWidth) {
                $rowText += $separator + $repair
                $repair = ''
            }
            $lines += $rowText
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


