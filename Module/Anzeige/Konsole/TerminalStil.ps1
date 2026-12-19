#requires -Version 7.6
# Farben sind optional. Keine Steuerzeichen bei umgeleiteter Ausgabe oder NO_COLOR.
function Test-CuiAnsiSupport {
    if ($script:Prefs.Colour -eq 'Monochrom') { return $false }
    if ($env:NO_COLOR -or $env:SBB_JRPG_NO_COLOR -eq '1') { return $false }
    if ($script:DisplaySession.Active -eq 'Avalonia') { return $true }
    try {
        return (-not [Console]::IsOutputRedirected -and $Host.UI.SupportsVirtualTerminal)
    }
    catch { return $false }
}

function Format-VisualColor([string]$Text, [string]$ColorRole, [switch]$Highlight) {
    if (-not (Test-CuiAnsiSupport)) { return $Text }
    $hexColor = [string]$script:VisualTheme[$ColorRole]
    if ($hexColor -notmatch '^#[0-9a-fA-F]{6}$') { return $Text }
    $foreground = $PSStyle.Foreground.FromRgb([Convert]::ToInt32($hexColor.Substring(1),16))
    $background = if ($Highlight) {
        $PSStyle.Background.FromRgb([Convert]::ToInt32($script:VisualTheme.AuswahlHintergrund.Substring(1),16))
    } else { '' }
    return ($foreground + $background + $Text + $PSStyle.Reset)
}

function Format-CuiAccent([string]$Text, [string]$Tone = 'Heading') {
    $role = switch ($Tone) {
        'Key' { 'Auswahl' }
        'Subheading' { 'Auswahl' }
        'Heading' { 'Titel' }
        default { $Tone }
    }
    return (Format-VisualColor $Text $role -Highlight:($Tone -eq 'Key'))
}


# Ein normaler Rahmen und ein deutlich sichtbarer Doppelrahmen für den Fokus.
function Format-CuiBorderCharacter([string]$Character, [bool]$Selected = $false) {
    $role = if ($Selected) { 'Auswahl' } else { 'Linie' }
    return (Format-VisualColor $Character $role)
}

function Format-CuiBorderLine {
    param([int]$Width, [switch]$Bottom, [bool]$Selected = $false)
    $left = if ($Selected) { if ($Bottom) { '╚' } else { '╔' } } else { if ($Bottom) { '└' } else { '┌' } }
    $right = if ($Selected) { if ($Bottom) { '╝' } else { '╗' } } else { if ($Bottom) { '┘' } else { '┐' } }
    $horizontal = if ($Selected) { '═' } else { '─' }
    return (Format-CuiBorderCharacter ($left + ($horizontal * ($Width - 2)) + $right) $Selected)
}

# Zwei Innenzellen bleiben für den Fokus reserviert, auch bei nicht ausgewählten Karten. Dadurch ändert die Auswahl keine Textposition.
function Format-CuiBorderedPanelLine {
    param([string]$Text, [int]$Width, [bool]$Selected = $false, [switch]$First)
    $vertical = if ($Selected) { '║' } else { '│' }
    $border = Format-CuiBorderCharacter $vertical $Selected
    $marker = if ($Selected -and $First) { Format-VisualColor '▶ ' 'Auswahl' } else { '  ' }
    $innerPanel = Format-CuiPanelLine -Text ($marker + $Text) -Width ($Width - 2)
    return ($border + $innerPanel + $border)
}

# SGR-Steuerfolgen tragen keine sichtbare Breite bei und dürfen nicht als Zeichen für den Umbruch zählen.
function Remove-CuiStyle([string]$Text) {
    return [regex]::Replace($Text, '\x1b\[[0-9;]*m', '')
}
function Get-CuiTextWidth([string]$Text) {
    return (Remove-CuiStyle $Text).Length
}

# Panel-Hintergrund bleibt auch nach farbigen Textabschnitten erhalten.
function Format-CuiPanelLine {
    param([string]$Text, [int]$Width, [string]$Role = 'Text')
    $padding = ' ' * [Math]::Max(0, $Width - (Get-CuiTextWidth $Text))
    if (-not (Test-CuiAnsiSupport)) { return ($Text + $padding) }
    $background = $PSStyle.Background.FromRgb([Convert]::ToInt32($script:VisualTheme.Panel.Substring(1),16))
    $foreground = $PSStyle.Foreground.FromRgb([Convert]::ToInt32($script:VisualTheme[$Role].Substring(1),16))
    $restoredStyle = $PSStyle.Reset + $background + $foreground
    return ($background + $foreground + $Text.Replace($PSStyle.Reset,$restoredStyle) + $padding + $PSStyle.Reset)
}
