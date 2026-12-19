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

# Nur SGR-Stile werden von unseren Format-Funktionen erzeugt. Breite immer ohne ANSI.
function Remove-CuiStyle([string]$Text) {
    return [regex]::Replace($Text, '\x1b\[[0-9;]*m', '')
}
function Get-CuiTextWidth([string]$Text) {
    return (Remove-CuiStyle $Text).Length
}
