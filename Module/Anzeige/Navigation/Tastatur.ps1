#requires -Version 7.6
# Menüschlüssel sind interne IDs. Der Spieler wählt mit der Tastatur.
$script:MenuEntries = [System.Collections.Generic.List[object]]::new()
$script:MenuGroup = 0
$script:MenuScreenRows = 0

function Test-KeyboardNavigation {
    try { return (-not [Console]::IsInputRedirected -and -not [Console]::IsOutputRedirected -and $Host.Name -eq 'ConsoleHost') }
    catch { return $false }
}
function Reset-MenuNavigation {
    $script:MenuEntries.Clear()
    $script:MenuGroup = 0
}
function Add-MenuEntry {
    param([string]$Key, [string]$Label, [int]$Column = 0, [int]$Row = 0, [int]$Left = -1, [int]$Top = -1, [int]$Width = 0, [int]$Height = 0)
    $script:MenuEntries.Add([pscustomobject]@{ Key = $Key; Label = (Remove-CuiStyle $Label); Column = $Column; Row = $Row; Left = $Left; Top = $Top; Width = $Width; Height = $Height })
}
# Geometrische Navigation: vertikal zur nächstgelegenen Spalte, horizontal innerhalb der Zeile.
function Get-NextMenuIndex {
    param([object[]]$Entries, [int]$Index, [string]$Direction)
    $current = $Entries[$Index]
    if ($Direction -in @('LeftArrow','RightArrow')) {
        $candidateIndex = if ($Direction -eq 'LeftArrow') { $Index - 1 } else { $Index + 1 }
        if ($candidateIndex -ge 0 -and $candidateIndex -lt $Entries.Count) { return $candidateIndex }
        return $Index
    }
    $targetRows = @($Entries | Where-Object { if ($Direction -eq 'UpArrow') { $_.Row -lt $current.Row } else { $_.Row -gt $current.Row } } | Select-Object -ExpandProperty Row -Unique)
    if ($targetRows.Count -eq 0) { return $Index }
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
# Fokuszeichen in der vorhandenen Karte; bei gescrollten Ansichten bleibt die Fusszeile lesbar.
function Set-MenuFocusMarker {
    param($Entry, [bool]$Selected)
    if ($Entry.Left -lt 0 -or $Entry.Top -lt 0 -or $Entry.Width -le 1 -or $Entry.Height -le 1) { return }
    try {
        $originalLeft = [Console]::CursorLeft
        $originalTop = [Console]::CursorTop
        if ($Entry.Top -lt [Console]::WindowTop -or $Entry.Top -ge ([Console]::WindowTop + [Console]::WindowHeight) -or $Entry.Left -ge [Console]::BufferWidth - 1) { return }
        $borderRole = if ($Selected) { 'Auswahl' } else { 'Linie' }
        $innerWidth = [Math]::Max(1,$Entry.Width - 2)
        [Console]::SetCursorPosition($Entry.Left,$Entry.Top)
        [Console]::Write((Format-CuiBorderLine -InnerWidth $innerWidth -Position 'Top' -BorderRole $borderRole))
        for ($rowOffset = 1; $rowOffset -lt ($Entry.Height - 1); $rowOffset++) {
            [Console]::SetCursorPosition($Entry.Left,$Entry.Top + $rowOffset)
            [Console]::Write((Format-CuiBorderCharacter '│' $borderRole))
            [Console]::SetCursorPosition($Entry.Left + $Entry.Width - 1,$Entry.Top + $rowOffset)
            [Console]::Write((Format-CuiBorderCharacter '│' $borderRole))
        }
        [Console]::SetCursorPosition($Entry.Left,$Entry.Top + $Entry.Height - 1)
        [Console]::Write((Format-CuiBorderLine -InnerWidth $innerWidth -Position 'Bottom' -BorderRole $borderRole))
        [Console]::SetCursorPosition($originalLeft,$originalTop)
    }
    catch { Write-Verbose $_.Exception.Message }
}
function Read-KeyboardMenu {
    param([object[]]$Entries, [string]$CancelKey = '0', [int]$InitialIndex = 0, [switch]$AllowPaging)
    if ($Entries.Count -eq 0) { return $CancelKey }
    $selectionIndex = [Math]::Max(0,[Math]::Min($InitialIndex,$Entries.Count - 1))
    $initialWidth = Get-CuiPhysicalWidth
    $initialHeight = Get-DisplayHeight
    Write-GameMessage 'Pfeiltasten: wählen  |  Enter / Leertaste: bestätigen  |  Esc: zurück'
    $canMarkCards = $script:MenuScreenRows + 2 -lt $initialHeight
    $previousIndex = -1
    $lastDisplayWidth = $initialWidth
    try {
        while ($true) {
            $currentDisplayWidth = Get-CuiPhysicalWidth
            if ($currentDisplayWidth -ne $lastDisplayWidth) { $canMarkCards = $false; $previousIndex = -1; $lastDisplayWidth = $currentDisplayWidth }
            if ($previousIndex -ne $selectionIndex) {
                if ($canMarkCards -and $previousIndex -ge 0 -and (Get-CuiPhysicalWidth) -eq $initialWidth -and (Get-DisplayHeight) -eq $initialHeight) { Set-MenuFocusMarker $Entries[$previousIndex] $false }
                if ($canMarkCards -and (Get-CuiPhysicalWidth) -eq $initialWidth -and (Get-DisplayHeight) -eq $initialHeight) { Set-MenuFocusMarker $Entries[$selectionIndex] $true }
                $labelWidth = [Math]::Max(1,(Get-DisplayWidth) - 4)
                $label = $Entries[$selectionIndex].Label
                if ($label.Length -gt $labelWidth) { $label = $label.Substring(0,$labelWidth) }
                $focusLine = Format-CuiPanelLine -Text ('▶ ' + $label) -Width (Get-DisplayWidth) -Role 'Auswahl'
                if (Test-CuiAnsiSupport) { [Console]::Write("`r`e[2K" + (' ' * (Get-CuiMargin)) + $focusLine + $PSStyle.Reset) }
                else { Write-Host ('Auswahl: ' + $label) }
                $previousIndex = $selectionIndex
            }
            $pressedKey = [Console]::ReadKey($true)
            switch ($pressedKey.Key.ToString()) {
                'Enter' { return $Entries[$selectionIndex].Key }
                'Spacebar' { return $Entries[$selectionIndex].Key }
                'Escape' { return $CancelKey }
                'PageUp' { if ($AllowPaging) { return 'PAGEUP' } }
                'PageDown' { if ($AllowPaging) { return 'PAGEDOWN' } }
                'Home' { $selectionIndex = 0 }
                'End' { $selectionIndex = $Entries.Count - 1 }
                { $_ -in @('UpArrow','DownArrow','LeftArrow','RightArrow') } {
                    $selectionIndex = Get-NextMenuIndex -Entries $Entries -Index $selectionIndex -Direction $_
                }
            }
        }
    }
    finally {
        if ($canMarkCards -and $previousIndex -ge 0 -and (Get-CuiPhysicalWidth) -eq $initialWidth -and (Get-DisplayHeight) -eq $initialHeight) { Set-MenuFocusMarker $Entries[$previousIndex] $false }
        if (Test-CuiAnsiSupport) { [Console]::Write("`r`e[2K") }
        Write-Host ''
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
function Read-WagonSelection {
    param([object[]]$Wagons, [string]$Prompt, [switch]$DerailedOnly)
    if (-not (Test-KeyboardNavigation)) {
        $options = [ordered]@{}
        for ($wagonIndex = 0; $wagonIndex -lt $Wagons.Count; $wagonIndex++) {
            if ($DerailedOnly -and -not $Wagons[$wagonIndex].Derailed) { continue }
            $options[[string]($wagonIndex + 1)] = (Get-WagonLabel $Wagons[$wagonIndex])
        }
        $options['0'] = 'Zurück'
        return (Read-MenuSelection -Options $options -Prompt $Prompt)
    }
    Clear-ScreenSafe
    Show-Section $Prompt
    $width = Get-DisplayWidth
    $columnCount = [Math]::Max(1,[int][Math]::Floor(($width + 3) / 32))
    $columnWidth = [int][Math]::Floor(($width - 3 * ($columnCount - 1)) / $columnCount)
    $cards = @(for ($wagonIndex = 0; $wagonIndex -lt $Wagons.Count; $wagonIndex++) {
        $wagon = $Wagons[$wagonIndex]
        if ($DerailedOnly -and -not $wagon.Derailed) { continue }
        $visual = Get-WagonVisual $wagon
        $label = ('Wagen {0}: {1}' -f ($wagonIndex + 1),(Get-WagonLabel $wagon))
        $lines = @(Split-DisplayText -Text $label -Width ($columnWidth - 2) | ForEach-Object { '  ' + $_ })
        $lines += ''
        $lines += @(Format-VisualSprite $visual.Name $visual.Role -Styled -Mini:($columnWidth -lt 17))
        $lines += ''
        $lines += ('HP {0}/{1} | P {2}/{3}' -f $wagon.HP,(Get-WagonMaximumHP $wagon),$wagon.Passengers,$wagon.Capacity)
        [pscustomobject]@{ Key = [string]($wagonIndex + 1); Label = $label; Lines = $lines }
    })
    if ($cards.Count -gt 0) { Show-CuiCardGrid -Cards $cards -ColumnWidth $columnWidth -ColumnCount $columnCount }
    else { Write-GameMessage 'Keine passenden Wagen vorhanden.' }
    Show-MenuOption '0' 'Zurück'
    return (Read-Choice -Prompt $Prompt)
}
function Read-SafeConfirmation([string]$Prompt) {
    $answer = Read-MenuSelection -Options ([ordered]@{ '0' = 'Nein / abbrechen'; 'JA' = 'Ja' }) -Prompt $Prompt
    return ($answer -eq 'JA')
}
