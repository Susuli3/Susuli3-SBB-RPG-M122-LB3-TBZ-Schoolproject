#requires -Version 7.6
# Katalog, Standardwerte und Schema liegen zusammen unter Module/Einstellungen/Konfiguration.
# Die Pfeile ändern genau einen Wert. Esc verlässt die Seite ohne Zusatzdialog.
function Show-OptionGroup([string]$Group) {
    $state = $script:DisplaySession
    $items = $state.Catalog[$Group]
    $index = 0
    while ($true) {
        Clear-ScreenSafe
        $width = [Math]::Min(96, (Get-DisplayWidth))
        $height = Get-DisplayHeight
        $visible = [Math]::Max(1, $height - 10)
        $first = [Math]::Max(0, $index - $visible + 1)
        $preview = $Group -eq 'Darstellung' -and $height -ge 26 -and (Test-CuiAnsiSupport)
        $room = $height - $items.Count - 10 - 9 * [int]$preview
        $spaced = $room -ge $items.Count -and $script:Prefs.Density -ne 'Kompakt'
        $padding = [Math]::Max(0,[int][Math]::Floor(($room - $items.Count * [int]$spaced) / 2))
        for ($i = 0; $i -lt $padding; $i++) { Write-GameMessage '' }
        $title = '  EINSTELLUNGEN    /    ' + $Group.ToUpperInvariant() + '    ·    ' + $state.Active
        $count = '' + ($index + 1) + ' / ' + $items.Count + '  '
        Show-CenteredLine (Format-CuiPanelLine ($title.PadRight([Math]::Max(0,$width - $count.Length)) + $count) $width 'Titel')
        Write-GameMessage ''
        for ($row = $first; $row -lt [Math]::Min($first + $visible, $items.Count); $row++) {
            $item = $items[$row]
            $role = if ($row -eq $index) { 'Auswahl' } else { 'Text' }
            $mark = if ($row -eq $index) { '  ▶  ' } else { '     ' }
            $label = ($mark + $item.Titel).PadRight([Math]::Min(40,[int]($width * 0.56)))
            $value = '‹ ' + $script:Prefs[$item.Id] + ' ›    '
            $text = $label.PadRight([Math]::Max(0,$width - $value.Length)) + $value
            if ($row -eq $index -and (Test-CuiAnsiSupport)) {
                Show-CenteredLine (Format-VisualColor $text 'Auswahl' -Highlight)
            } else { Show-CenteredLine (Format-CuiPanelLine $text $width $role) }
            if ($spaced) { Write-GameMessage '' }
        }
        $current = $items[$index]
        Write-GameMessage ''
        foreach ($line in @(Split-DisplayText -Text $current.Hinweis -Width $width)) { Show-CenteredLine $line }
        if ($preview) {
            Write-GameMessage ''
            $sample = @{ Wagons = @(@{Kind='Second'},@{Kind='First'},@{Kind='Restaurant'}) }
            foreach ($line in @(Format-TrainArt $sample $width -Styled)) { Show-CenteredLine $line }
            Write-GameMessage ''
        }
        if (Test-KeyboardNavigation) {
            Show-CenteredLine (Format-CuiAccent '↑ ↓  Auswahl      ← → / Enter  Ändern      Esc  Zurück' 'Auswahl')
            $key = (Read-JrpgKey).Key.ToString()
        } else {
            $key = switch (Read-JrpgText 'W/S wählen, A/D ändern, 0 zurück') {
                'W' { 'UpArrow' }
                'S' { 'DownArrow' }
                'A' { 'LeftArrow' }
                'D' { 'RightArrow' }
                default { 'Escape' }
            }
        }
        switch ($key) {
            'Escape' { return }
            'UpArrow' { $index = if ($index -eq 0 -and $script:Prefs.Wrap -eq 'Ein') { $items.Count - 1 } else { [Math]::Max(0,$index - 1) } }
            'DownArrow' { $index = if ($index -eq $items.Count - 1 -and $script:Prefs.Wrap -eq 'Ein') { 0 } else { [Math]::Min($items.Count - 1,$index + 1) } }
            'Home' { $index = 0 }
            'End' { $index = $items.Count - 1 }
            { $_ -in @('LeftArrow','RightArrow','Enter','Spacebar') } {
                $values = @($current.Werte)
                $position = [array]::IndexOf($values,$script:Prefs[$current.Id])
                $step = if ($key -eq 'LeftArrow') { -1 } else { 1 }
                $script:Prefs[$current.Id] = $values[($position + $step + $values.Count) % $values.Count]
                if ($current.Id -eq 'Pixels') { Import-AnimationTimeline }
                if ($current.Id -eq 'Remember') { $state.Memory.Clear() }
                if ($current.Id -eq 'LastSlot') { $script:Prefs.LastFile = '' }
                if ($current.Id -eq 'Cache') { $state.CacheRevision = 1 + [int]$state.CacheRevision }
                Save-JrpgPreferences
                Update-JrpgStyle
            }
        }
    }
}

function Show-JrpgOptions([switch]$OfflineForced) {
    $state = $script:DisplaySession
    while ($true) {
        Clear-ScreenSafe
        $width = [Math]::Min(120,(Get-DisplayWidth))
        $height = Get-DisplayHeight
        if ($height -ge 34 -and $width -ge 90) {
            for ($i = 0; $i -lt [int](($height - 30) / 2); $i++) { Write-GameMessage '' }
            Show-TitleArt
            Write-GameMessage ''
        }
        Show-CenteredLine (Format-CuiPanelLine ('  EINSTELLUNGEN     /     ' + $state.Active + '     ·     Nächster Start   ' + $script:Prefs.Renderer) $width 'Titel')
        if ($OfflineForced) { Show-CenteredLine 'Für diese Sitzung wurde Offline erzwungen.' }
        if ($state.Windowed) { Show-CenteredLine 'Fenstermodus durch Startparameter vorgegeben.' }
        if ($state.Notice) { Show-CenteredLine $state.Notice }
        Write-GameMessage ''
        $menu = [ordered]@{}
        $groups = @($state.Catalog.Keys)
        for ($n = 0; $n -lt $groups.Count; $n++) { $menu[[string]($n + 1)] = $groups[$n] }
        $menu['T'] = if ($script:Prefs.Replay) { 'Einführung im Depot · Ein' } else { 'Einführung im Depot · Aus' }
        $menu['R'] = 'Standardwerte wiederherstellen'
        $menu['H'] = 'Anleitung'
        $menu['0'] = 'Zurück'
        Show-MenuGrid $menu -MaxWidth $width -Centered
        $choice = Read-Choice 'Einstellungen'
        switch ($choice) {
            'T' { $script:Prefs.Replay = -not $script:Prefs.Replay; Save-JrpgPreferences }
            'R' {
                Clear-ScreenSafe
                if (Read-SafeConfirmation 'Einstellungen zurücksetzen? Spielstände bleiben erhalten.') {
                    Reset-JrpgPreferences
                    Import-AnimationTimeline
                    $state.CacheRevision = 1 + [int]$state.CacheRevision
                    Update-JrpgStyle
                }
            }
            'H' { Show-GameHelp 'Settings' }
            '0' { return }
            default {
                if (-not $choice) { return }
                if ($menu.Contains($choice)) { Show-OptionGroup $menu[$choice] }
            }
        }
    }
}
