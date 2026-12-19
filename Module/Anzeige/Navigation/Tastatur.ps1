#requires -Version 7.6
# Menüschlüssel sind interne IDs. Der Spieler wählt mit der Tastatur.
$script:MenuEntries = [System.Collections.Generic.List[object]]::new()
$script:MenuGroup = 0
$script:MenuPageLines = [System.Collections.Generic.List[string]]::new()

# Nur echte interaktive Hosts können ReadKey verwenden; umgeleitete Ausgaben behalten deshalb die textbasierte Bedienung.
function Test-KeyboardNavigation {
    if ($script:DisplaySession.Active -eq 'Avalonia') { return $true }
    try { return (-not [Console]::IsInputRedirected -and -not [Console]::IsOutputRedirected -and $Host.Name -eq 'ConsoleHost') }
    catch { return $false }
}
function Reset-MenuNavigation {
    $script:MenuEntries.Clear()
    $script:MenuGroup = 0
}
function Add-MenuEntry {
    param([string]$Key, [string]$Label, [int]$Column = 0, [int]$Row = 0, [int]$PageRow = -1, $Layout, [int]$Height = 0)
    $script:MenuEntries.Add([pscustomobject]@{ Key = $Key; Label = (Remove-CuiStyle $Label); Column = $Column; Row = $Row; PageRow = $PageRow; Layout = $Layout; Height = $Height })
}
# Geometrische Navigation: vertikal zur nächstgelegenen Spalte, horizontal innerhalb der Zeile.
function Get-NextMenuIndex {
    param([object[]]$Entries, [int]$Index, [string]$Direction)
    $current = $Entries[$Index]
    if ($Direction -in @('LeftArrow','RightArrow')) {
        $candidateIndex = if ($Direction -eq 'LeftArrow') { $Index - 1 } else { $Index + 1 }
        if ($candidateIndex -ge 0 -and $candidateIndex -lt $Entries.Count) { return $candidateIndex }
        if ($script:Prefs.Wrap -eq 'Ein') { return (($candidateIndex + $Entries.Count) % $Entries.Count) }
        return $Index
    }
    $targetRows = @($Entries | Where-Object { if ($Direction -eq 'UpArrow') { $_.Row -lt $current.Row } else { $_.Row -gt $current.Row } } | Select-Object -ExpandProperty Row -Unique)
    if ($targetRows.Count -eq 0) {
        if ($script:Prefs.Wrap -ne 'Ein') { return $Index }
        $targetRows = @($Entries.Row)
    }
    $targetRow = if ($Direction -eq 'UpArrow') { ($targetRows | Measure-Object -Maximum).Maximum } else { ($targetRows | Measure-Object -Minimum).Minimum }
    $bestIndex = $Index
    $bestDistance = [int]::MaxValue
    for ($entryIndex = 0; $entryIndex -lt $Entries.Count; $entryIndex++) {
        if ($Entries[$entryIndex].Row -ne $targetRow) { continue }
        $distance = [Math]::Abs($Entries[$entryIndex].Column - $current.Column)
        if ($distance -lt $bestDistance) { $bestDistance = $distance; $bestIndex = $entryIndex }
    }
    return $bestIndex
}
# Sichtfenster folgt dem Fokus. Die Kartenposition ist relativ zum Seitenmodell,
# nicht zur Cursorposition eines eventuell bereits gescrollten Terminals.
function Get-MenuViewportStart {
    param([int]$CurrentStart, [int]$CardTop, [int]$CardHeight, [int]$VisibleRows, [int]$PageLength)
    $start = $CurrentStart
    if ($CardTop -lt $start) { $start = $CardTop }
    elseif (($CardTop + $CardHeight) -gt ($start + $VisibleRows)) {
        $start = if ($CardHeight -gt $VisibleRows) { $CardTop } else { $CardTop + $CardHeight - $VisibleRows }
    }
    return [Math]::Max(0,[Math]::Min($start,[Math]::Max(0,$PageLength - $VisibleRows)))
}

# Die Fusszeile ist ein eigener Bereich. Ein Kartenraster passt entweder vollständig
# in das Sichtfenster oder wird erst beim Scrollen gezeigt. Extrem hohe Karten
# dürfen ausnahmsweise ausschnittweise erscheinen, damit die Auswahl erreichbar bleibt.
function Get-MenuViewportRange {
    param([object[]]$Entries, $Entry, [int]$CurrentStart, [int]$VisibleRows, [int]$PageLength)
    $start = Get-MenuViewportStart -CurrentStart $CurrentStart -CardTop $Entry.PageRow -CardHeight $Entry.Height -VisibleRows $VisibleRows -PageLength $PageLength
    $groups = @($Entries | Where-Object { $_.PageRow -ge 0 -and $_.Height -gt 0 } | Sort-Object PageRow -Unique)
    foreach ($group in $groups) {
        $groupEnd = $group.PageRow + $group.Height
        if ($start -gt $group.PageRow -and $start -lt $groupEnd) {
            # Bei einem angeschnittenen Raster oberhalb des Fokus am nächsten Raster beginnen.
            $start = if ($group.PageRow -eq $Entry.PageRow) { $group.PageRow } else { $groupEnd }
        }
    }
    $end = [Math]::Min($PageLength, $start + $VisibleRows)
    foreach ($group in $groups) {
        if ($group.PageRow -gt $start -and $group.PageRow -lt $end -and
            ($group.PageRow + $group.Height) -gt $end) {
            $end = $group.PageRow
            break
        }
    }
    return [pscustomobject]@{ Start = $start; End = $end }
}

# Nur die betroffene Kartenreihe wird neu formatiert. Alle übrigen Zeilen des Seitenmodells bleiben unverändert.
function Get-FocusedMenuPage {
    param([string[]]$Page, $Entry, [int]$Margin)
    $result = [string[]]$Page.Clone()
    $layout = $Entry.Layout
    if ($null -eq $layout -or $Entry.PageRow -lt 0) { return $result }
    $focusedLines = @(Format-CuiCardGrid -Cards $layout.Cards -ColumnWidth $layout.Width -ColumnCount $layout.Columns -Compact:$layout.Compact -Centered:$layout.Centered -MaxWidth $layout.MaxWidth -SelectedIndex $Entry.Column)
    for ($rowIndex = 0; $rowIndex -lt $focusedLines.Count; $rowIndex++) {
        $pageIndex = $Entry.PageRow + $rowIndex
        if ($pageIndex -ge $result.Count) { break }
        $result[$pageIndex] = if ($focusedLines[$rowIndex].Length -eq 0) { '' } else { (' ' * $Margin) + $focusedLines[$rowIndex] }
    }
    return $result
}

# Absolute Cursorpositionen verhindern, dass die letzte sichtbare Kartenzeile durch die Bedienleiste nach oben verschoben wird.
function Show-KeyboardMenuViewport {
    param([string[]]$Page, $Entry, [int]$Start, [int]$End, [int]$Height)
    $visibleRows = [Math]::Max(1,$Height - 2)
    $focusedPage = @(Get-FocusedMenuPage -Page $Page -Entry $Entry -Margin (Get-CuiMargin))
    $screen = [System.Text.StringBuilder]::new()
    for ($rowIndex = 0; $rowIndex -lt $visibleRows; $rowIndex++) {
        $pageIndex = $Start + $rowIndex
        $line = if ($pageIndex -lt $End -and $pageIndex -lt $focusedPage.Count) { $focusedPage[$pageIndex] } else { '' }
        [void]$screen.Append("`e[$($rowIndex + 1);1H`e[2K" + $line + $PSStyle.Reset)
    }
    $labelWidth = [Math]::Max(1,(Get-DisplayWidth) - 4)
    $label = $Entry.Label
    if ($label.Length -gt $labelWidth) { $label = $label.Substring(0,$labelWidth) }
    $instructions = 'Pfeiltasten: wählen | Enter / Leertaste: bestätigen | Esc: zurück'
    $physicalWidth = Get-CuiPhysicalWidth
    if ($script:Prefs.Saved -eq 'Ein' -and $script:DisplaySession.LastWrite) {
        $saved = '   |   Gesichert ' + $script:DisplaySession.LastWrite
        if (($instructions + $saved).Length -le $physicalWidth) { $instructions += $saved }
    }
    if ($instructions.Length -gt $physicalWidth) { $instructions = '↑↓←→  Enter  Esc' }
    # Der Hinweis steht immer in der reservierten Fusszeile, nie im letzten Kartenrahmen.
    $scrollHint = if ($Start -gt 0 -and $End -lt $Page.Count) { '  |  ↑↓ Scrollen' } elseif ($End -lt $Page.Count) { '  |  ↓ Weitere Einträge' } elseif ($Start -gt 0) { '  |  ↑ Weitere Einträge' } else { '' }
    if (($instructions + $scrollHint).Length -le $physicalWidth) { $instructions += $scrollHint }
    $focusLine = Format-CuiPanelLine -Text ('▶ ' + $label) -Width (Get-DisplayWidth) -Role 'Auswahl'
    [void]$screen.Append("`e[$($visibleRows + 1);1H`e[2K" + $instructions)
    [void]$screen.Append("`e[$($visibleRows + 2);1H`e[2K" + (' ' * (Get-CuiMargin)) + $focusLine + $PSStyle.Reset)
    if ($script:DisplaySession.Active -eq 'Avalonia') {
        [void]$script:DisplaySession.Buffer.Clear()
        Write-JrpgRaw "`e[2J"
    }
    Write-JrpgRaw ($screen.ToString())
}

function Read-KeyboardMenu {
    param([object[]]$Entries, [string]$CancelKey = '0', [int]$InitialIndex = 0, [switch]$AllowPaging, [switch]$AllowArchive)
    if ($Entries.Count -eq 0) { return $CancelKey }
    $selectionIndex = [Math]::Max(0,[Math]::Min($InitialIndex,$Entries.Count - 1))
    $page = $script:MenuPageLines.ToArray()
    $initialWidth = Get-CuiPhysicalWidth
    $initialHeight = Get-DisplayHeight
    $useViewport = ((Test-CuiAnsiSupport) -or $script:DisplaySession.Active -eq 'Avalonia') -and $page.Count -gt 0 -and $initialHeight -ge 8
    $previousIndex = -1
    $viewportStart = 0
    $cursorHidden = $false
    try {
        if ($useViewport) { Write-JrpgRaw ("`e[?25l"); $cursorHidden = $true }
        else { Write-GameMessage 'Pfeiltasten: wählen | Enter / Leertaste: bestätigen | Esc: zurück' }
        while ($true) {
            if ($useViewport -and ((Get-CuiPhysicalWidth) -ne $initialWidth -or (Get-DisplayHeight) -ne $initialHeight)) {
                # Die gespeicherte Seite gehört zur alten Fenstergrösse. Bis zur
                # nächsten regulären Ansicht nur die sichere Fusszeile verwenden.
                $useViewport = $false
                $previousIndex = -1
                Write-JrpgRaw ("`e[?25h")
                $cursorHidden = $false
            }
            if ($previousIndex -ne $selectionIndex) {
                $entry = $Entries[$selectionIndex]
                if ($useViewport) {
                    if ($selectionIndex -eq 0 -and $script:Prefs.Top -eq 'Seitenanfang') { $viewportStart = 0 }
                    $range = Get-MenuViewportRange -Entries $Entries -Entry $entry -CurrentStart $viewportStart -VisibleRows ($initialHeight - 2) -PageLength $page.Count
                    $viewportStart = $range.Start
                    Show-KeyboardMenuViewport -Page $page -Entry $entry -Start $range.Start -End $range.End -Height $initialHeight
                }
                else {
                    $labelWidth = [Math]::Max(1,(Get-DisplayWidth) - 4)
                    $label = $entry.Label
                    if ($label.Length -gt $labelWidth) { $label = $label.Substring(0,$labelWidth) }
                    $focusLine = Format-CuiPanelLine -Text ('▶ ' + $label) -Width (Get-DisplayWidth) -Role 'Auswahl'
                    if (Test-CuiAnsiSupport) { Write-JrpgRaw ("`r`e[2K" + (' ' * (Get-CuiMargin)) + $focusLine + $PSStyle.Reset) }
                    else { Write-Host ('▶ ' + $label) }
                }
                $previousIndex = $selectionIndex
            }
            $pressedKey = (Read-JrpgKey)
            if ($AllowArchive -and (Test-ArchiveShortcut $pressedKey)) { return 'ARCHIVE' }
            switch ($pressedKey.Key.ToString()) {
                'Enter' { return $Entries[$selectionIndex].Key }
                'Spacebar' { return $Entries[$selectionIndex].Key }
                'Escape' { return $CancelKey }
                'PageUp' { if ($AllowPaging) { return 'PAGEUP' } }
                'PageDown' { if ($AllowPaging) { return 'PAGEDOWN' } }
                'Home' {
                    $selectionIndex = 0
                    # Home setzt das Sichtfenster explizit an den Seitenanfang.
                    $viewportStart = 0
                    $previousIndex = -1
                }
                'End' { $selectionIndex = $Entries.Count - 1 }
                { $_ -in @('UpArrow','DownArrow','LeftArrow','RightArrow') } {
                    $selectionIndex = Get-NextMenuIndex -Entries $Entries -Index $selectionIndex -Direction $_
                }
            }
        }
    }
    finally {
        if (Test-CuiAnsiSupport) { Write-JrpgRaw ("`r`e[2K" + $PSStyle.Reset) }
        if ($cursorHidden) { Write-JrpgRaw ("`e[?25h") }
        if ($script:DisplaySession.Active -ne 'Avalonia') { Write-Host '' }
    }
}
# Auswahldialoge nach einer Hauptmenüentscheidung, z.B. Wagen oder Spielstände.
function Read-MenuSelection {
    param([System.Collections.IDictionary]$Options, [string]$Prompt = 'Auswahl', [string]$CancelKey = '0', [int]$InitialIndex = 0)
    Reset-MenuNavigation
    Show-Subsection $Prompt
    Show-MenuGrid $Options
    return (Read-Choice -Prompt $Prompt -CancelKey $CancelKey -InitialIndex $InitialIndex)
}
# Die Wagenkarten behalten ihre ursprüngliche Reihenfolge und Pixelgrösse.
# Die Rahmen und der Fokus gehören weiterhin zum gemeinsamen Kartenraster.
function Get-WagonSelectionCards {
    param([object[]]$Wagons, [int]$ColumnWidth, [switch]$DerailedOnly)
    for ($wagonIndex = 0; $wagonIndex -lt $Wagons.Count; $wagonIndex++) {
        $wagon = $Wagons[$wagonIndex]
        if ($DerailedOnly -and -not $wagon.Derailed) { continue }
        $visual = Get-WagonVisual $wagon
        $label = ('Wagen {0}: {1}' -f ($wagonIndex + 1),(Get-WagonLabel $wagon))
        $lines = @(Split-DisplayText -Text $label -Width ($ColumnWidth - 4))
        $lines += ''
        $lines += @(Format-VisualSprite $visual.Name $visual.Role -Styled -Mini:($ColumnWidth -lt 19))
        $lines += ''
        $lines += @(Split-DisplayText -Text ('HP {0}/{1} | P {2}/{3}' -f $wagon.HP,(Get-WagonMaximumHP $wagon),$wagon.Passengers,$wagon.Capacity) -Width ($ColumnWidth - 4))
        [pscustomobject]@{ Key = [string]($wagonIndex + 1); Label = $label; Lines = $lines }
    }
}

function Read-WagonSelection {
    param(
        [object[]]$Wagons,
        [string]$Prompt,
        [switch]$DerailedOnly,
        $Formation,
        [int]$MovingWagonIndex = -1
    )
    $hasFormation = $null -ne $Formation
    if (-not (Test-KeyboardNavigation)) {
        if ($hasFormation) {
            Clear-ScreenSafe
            Show-Section (Get-GameText 'DepotHub.WagenUmpositionierenReihenfolgeBestimmtTrefferziel')
            Show-TrainArt $Formation
        }
        $options = [ordered]@{}
        for ($wagonIndex = 0; $wagonIndex -lt $Wagons.Count; $wagonIndex++) {
            if ($DerailedOnly -and -not $Wagons[$wagonIndex].Derailed) { continue }
            $options[[string]($wagonIndex + 1)] = (Get-WagonLabel $Wagons[$wagonIndex])
        }
        $options['0'] = 'Zurück'
        return (Read-MenuSelection -Options $options -Prompt $Prompt)
    }
    Clear-ScreenSafe
    if ($hasFormation) {
        # Beim Umpositionieren bleibt der Zug wie in der ursprünglichen Builder-Ansicht sichtbar.
        # Beide Auswahlschritte verwenden dieselbe Darstellung und dieselben Wagenpositionen.
        Show-Section (Get-GameText 'DepotHub.WagenUmpositionierenReihenfolgeBestimmtTrefferziel')
        Show-TrainArt $Formation
        if ($MovingWagonIndex -ge 0 -and $MovingWagonIndex -lt $Wagons.Count) {
            Write-GameMessage ((Get-GameText 'DepotHub.UmpositionierungAusgewaehlterWagen') -f ($MovingWagonIndex + 1),(Get-WagonLabel $Wagons[$MovingWagonIndex]))
        }
        Show-Subsection $Prompt
    }
    else { Show-Section $Prompt }
    $width = Get-DisplayWidth
    $columnCount = [Math]::Max(1,[int][Math]::Floor(($width + 3) / 32))
    $columnWidth = [int][Math]::Floor(($width - 3 * ($columnCount - 1)) / $columnCount)
    $cards = @(Get-WagonSelectionCards -Wagons $Wagons -ColumnWidth $columnWidth -DerailedOnly:$DerailedOnly)
    if ($cards.Count -gt 0) {
        Show-CuiCardGrid -Cards $cards -ColumnWidth $columnWidth -ColumnCount $columnCount
    }
    else { Write-GameMessage 'Keine passenden Wagen vorhanden.' }
    Show-MenuOption '0' 'Zurück'
    # Das Ziel beginnt beim gewählten Wagen. Ein versehentliches Bestätigen verschiebt ihn nicht.
    $initialIndex = 0
    if ($hasFormation -and $MovingWagonIndex -ge 0 -and $MovingWagonIndex -lt $cards.Count) {
        $initialIndex = $MovingWagonIndex
    }
    return (Read-Choice -Prompt $Prompt -InitialIndex $initialIndex)
}
function Read-SafeConfirmation([string]$Prompt) {
    $answer = Read-MenuSelection -Options ([ordered]@{ '0' = 'Nein / abbrechen'; 'JA' = 'Ja' }) -Prompt $Prompt
    return ($answer -eq 'JA')
}
