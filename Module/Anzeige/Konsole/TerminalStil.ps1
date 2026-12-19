#requires -Version 7.6
# Farben sind optional. Keine Steuerzeichen bei umgeleiteter Ausgabe oder NO_COLOR.
function Test-CuiAnsiSupport {
    if ($env:NO_COLOR -or $env:SBB_JRPG_NO_COLOR -eq '1') { return $false }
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


function Format-CuiBorderCharacter([string]$Character, [string]$BorderRole = 'Linie') {
    return (Format-VisualColor $Character $BorderRole)
}

function Format-CuiBorderedPanelLine {
    param([string]$Text, [int]$InnerWidth, [string]$Role = 'Text', [string]$BorderRole = 'Linie')
    $leftBorder = Format-CuiBorderCharacter '│' $BorderRole
    $rightBorder = Format-CuiBorderCharacter '│' $BorderRole
    $innerPanel = Format-CuiPanelLine -Text $Text -Width $InnerWidth -Role $Role
    return ($leftBorder + $innerPanel + $rightBorder)
}

function Format-CuiBorderLine {
    param([int]$InnerWidth, [string]$Position = 'Top', [string]$BorderRole = 'Linie')
    $leftCharacter = if ($Position -eq 'Bottom') { '└' } else { '┌' }
    $rightCharacter = if ($Position -eq 'Bottom') { '┘' } else { '┐' }
    return ((Format-CuiBorderCharacter $leftCharacter $BorderRole) +
        (Format-CuiBorderCharacter ('─' * [Math]::Max(0,$InnerWidth)) $BorderRole) +
        (Format-CuiBorderCharacter $rightCharacter $BorderRole))
}

# Nur SGR-Stile werden von unseren Format-Funktionen erzeugt. Breite immer ohne ANSI.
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
