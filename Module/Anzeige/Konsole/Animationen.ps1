#requires -Version 7.6
# Optionale Konsolenanimationen mit Fallback.

# Animationen sind rein optisch. Beim Umleiten von Ein-/Ausgaben oder bei
# fehlender Konsolenunterstützung erfolgt keine Bewegung. Niemals für Tests.
function Test-ConsoleAnimation {
    if ($env:SBB_JRPG_ANIMATIONS -eq '0') { return $false }
    try {
        if ([Console]::IsOutputRedirected -or [Console]::IsInputRedirected) { return $false }
        if ([Console]::BufferWidth -lt 25 -or [Console]::BufferHeight -lt 4) { return $false }
        return $true
    }
    catch { return $false }
}

# Show-ConsolePulse: Kurze, optionale Rückmeldung ohne externe Bibliotheken.
# Cursorposition wird nur verwendet, wenn eine echte Konsole vorliegt.
function Show-ConsolePulse([string]$Label = (Get-GameText 'Konsole.Aktion')) {
    if (-not (Test-ConsoleAnimation)) { return }
    try {
        $cursorColumn = [Console]::CursorLeft
        $cursorRow = [Console]::CursorTop
        if ($cursorRow -ge [Console]::BufferHeight - 2) { return }
        $animationWidth = [Math]::Max(0, [Math]::Min(12, [Console]::BufferWidth - $cursorColumn - 17))
        if ($animationWidth -lt 4) { return }
        for ($animationStep = 1; $animationStep -le 3; $animationStep++) {
            [Console]::SetCursorPosition($cursorColumn, $cursorRow)
            $filledLength = [Math]::Min($animationWidth, [int][Math]::Ceiling($animationWidth * $animationStep / 3.0))
            [Console]::Write(('    {0} [{1}{2}]' -f $Label, ('=' * $filledLength), (' ' * ($animationWidth - $filledLength))))
            Start-Sleep -Milliseconds 55
        }
        [Console]::SetCursorPosition($cursorColumn, $cursorRow)
        [Console]::Write((' ' * ([Math]::Min([Console]::BufferWidth - $cursorColumn - 1, $animationWidth + $Label.Length + 8))))
        [Console]::SetCursorPosition($cursorColumn, $cursorRow)
    }
    catch { } # Ein ungeeigneter Host darf die Spiellogik nie unterbrechen.
}
