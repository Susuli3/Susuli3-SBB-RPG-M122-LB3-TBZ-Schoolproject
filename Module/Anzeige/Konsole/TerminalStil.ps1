#requires -Version 7.6
# Optionale ANSI-Farben, unabhängig von der Spiellogik.

# Einfache Textausgabe bleibt in umgeleiteten/ungeeigneten Terminals verfuegbar.
# ANSI-Ausgabe ist optional und hat KEINEN Einfluss auf die Spiellogik.
function Test-CuiAnsiSupport {
    if ($env:NO_COLOR -or $env:SBB_JRPG_NO_COLOR -eq '1') { return $false }
    try {
        if ([Console]::IsOutputRedirected) { return $false }
        if (-not $Host.UI.SupportsVirtualTerminal) { return $false }
        return $true
    }
    catch { return $false }
}

function Format-CuiAccent([string]$Text, [string]$Tone = 'Heading') {
    if (-not (Test-CuiAnsiSupport)) { return $Text }
    $foreground = switch ($Tone) {
        'Key' { $PSStyle.Foreground.BrightCyan }
        'Subheading' { $PSStyle.Foreground.BrightYellow }
        default { $PSStyle.Foreground.BrightCyan + $PSStyle.Bold }
    }
    return ($foreground + $Text + $PSStyle.Reset)
}
