#requires -Version 7.6
# Eigenes Aktenfenster, unabhängig von den Spielkarten. Die originale Palette bleibt bestehen.
function Get-ArchiveFrameWidth {
    return [Math]::Min(104,(Get-DisplayWidth))
}

function Format-ArchiveFrameRow {
    param([string]$Text, [int]$Width)
    $inside = $Width - 4
    if ((Get-CuiTextWidth $Text) -gt $inside) {
        $Text = (Remove-CuiStyle $Text).Substring(0,$inside-1) + '…'
    }
    $border = Format-CuiAccent '│' 'Linie'
    return ($border + ' ' + (Format-CuiPanelLine -Text $Text -Width $inside) + ' ' + $border)
}

function Show-ArchiveFrame {
    param([string]$Label, [string[]]$Body, [string]$Status, [string]$Hint, [int]$Width)
    # Sechs Rahmen-/Statuszeilen, eine Bedienzeile und eine freie Terminalzeile.
    $line = '─' * ($Width-2)
    $divider = Format-CuiAccent ('├' + $line + '┤') 'Linie'
    Show-CenteredLine (Format-CuiAccent ('┌' + $line + '┐') 'Linie')
    Show-CenteredLine (Format-ArchiveFrameRow (Format-CuiAccent ('WERKSTATT-OS / ' + $Label) 'Auswahl') $Width)
    Show-CenteredLine $divider
    foreach ($row in $Body) { Show-CenteredLine (Format-ArchiveFrameRow $row $Width) }
    Show-CenteredLine $divider
    Show-CenteredLine (Format-ArchiveFrameRow (Format-CuiAccent $Status 'Warnung') $Width)
    Show-CenteredLine (Format-CuiAccent ('└' + $line + '┘') 'Linie')
    Show-CenteredLine (Format-CuiAccent $Hint 'NebenText')
}

# Aktenindex mit Seitenvorschau. Kleine Fenster erhalten eine einspaltige Liste.
# Der Fokus bleibt beim Rückweg aus einer Akte an derselben Position.
function Read-ArchiveIndex {
    param([string]$Title, [object[]]$Records, [int]$InitialIndex = 0)
    if ($Records.Count -eq 0) { return -1 }
    $selection = [Math]::Max(0,[Math]::Min($InitialIndex,$Records.Count-1))
    $offset = 0
    while ($true) {
        Clear-ScreenSafe
        $width = Get-ArchiveFrameWidth
        $inside = $width - 4
        $rows = [Math]::Max(1,[Math]::Min(22,(Get-DisplayHeight)-8))
        $split = $inside -ge 73
        $listWidth = if ($split) { [int][Math]::Floor(($inside-3)*0.48) } else { $inside }
        $previewWidth = $inside - $listWidth - 3
        if ($selection -lt $offset) { $offset = $selection }
        if ($selection -ge ($offset+$rows)) { $offset = $selection-$rows+1 }
        $offset = [Math]::Min($offset,[Math]::Max(0,$Records.Count-$rows))
        $record = $Records[$selection]
        $preview = @()
        if ($split) {
            # Nur die bereits gelesenen Dokumentdaten, kein ausgeführtes HTML.
            $preview = @((Format-CuiAccent 'AKTENVORSCHAU' 'Warnung'), '')
            if ($record.PSObject.Properties['Art'] -and $previewWidth -ge 22) {
                $preview += @(foreach ($mask in $record.Art) { Format-VisualSpriteRow $mask 'Spieler' -Styled })
                $preview += ''
            }
            $preview += @(Get-ArchiveReadingLines -Text $record.Text -Width $previewWidth)
        }
        $body = @(for ($row=0;$row -lt $rows;$row++) {
            $index = $offset+$row
            $left = ''
            if ($index -lt $Records.Count) {
                $label = [string]$Records[$index].Title
                $prefix = if ($index -eq $selection) { '▶ ' } else { '  ' }
                if (-not (Test-KeyboardNavigation)) { $prefix = "$($index+1). " }
                $available = $listWidth-$prefix.Length
                if ($label.Length -gt $available) { $label=$label.Substring(0,$available-1)+'…' }
                $left = ($prefix+$label).PadRight($listWidth)
                if ($index -eq $selection) { $left = Format-VisualColor $left 'Auswahl' -Highlight }
            }
            $left += ' ' * [Math]::Max(0,$listWidth-(Get-CuiTextWidth $left))
            if ($split) {
                $right = if ($row -lt $preview.Count) { $preview[$row] } else { '' }
                $left + (Format-CuiAccent ' │ ' 'Linie') + $right
            } else { $left }
        })
        $status = ('AKTE {0:00}/{1:00}  |  SCHREIBGESCHÜTZT' -f ($selection+1),$Records.Count)
        $hint = if ($width -ge 65) { '↑ ↓ Auswahl  |  Bild ↑ ↓ Blättern  |  Enter Öffnen  |  Esc Zurück' } else { '↑↓ Enter Esc' }
        Show-ArchiveFrame -Label $Title -Body $body -Status $status -Hint $hint -Width $width
        if (-not (Test-KeyboardNavigation)) {
            $inputText = Read-Host 'Akte (Nummer) / 0 zurück'
            return (ConvertTo-SelectionIndex -Text $inputText -Count $Records.Count)
        }
        switch ([Console]::ReadKey($true).Key.ToString()) {
            'Escape' { return -1 }
            'UpArrow' { $selection=[Math]::Max(0,$selection-1) }
            'DownArrow' { $selection=[Math]::Min($Records.Count-1,$selection+1) }
            'PageUp' { $selection=[Math]::Max(0,$selection-$rows) }
            'PageDown' { $selection=[Math]::Min($Records.Count-1,$selection+$rows) }
            'Home' { $selection=0 }
            'End' { $selection=$Records.Count-1 }
            { $_ -in @('Enter','Spacebar') } { return $selection }
        }
    }
}
