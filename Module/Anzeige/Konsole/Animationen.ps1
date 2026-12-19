#requires -Version 7.6
# Animationen sind optional; keine Spielwerte oder Zufallszahlen verändern.
function Test-ConsoleAnimation {
    if ($env:SBB_JRPG_ANIMATIONS -eq '0') { return $false }
    try {
        if ([Console]::IsOutputRedirected -or [Console]::IsInputRedirected) { return $false }
        return ($Host.Name -eq 'ConsoleHost' -and (Get-DisplayWidth) -ge 30)
    }
    catch { return $false }
}

# Die Rückmeldung dauert sichtbar länger und bleibt als letzte Zeile stehen.
function Show-ConsolePulse([string]$Label = (Get-GameText 'Konsole.Aktion')) {
    if (-not (Test-ConsoleAnimation)) { return }
    try {
        $width = Get-DisplayWidth
        $labelWidth = [Math]::Max(1, $width - 20)
        $shortLabel = if ($Label.Length -gt $labelWidth) { $Label.Substring(0,$labelWidth) } else { $Label }
        for ($animationStep = 1; $animationStep -le 4; $animationStep++) {
            $filledLength = $animationStep * 3
            $frame = '  {0} [{1}{2}]' -f $shortLabel, ('=' * $filledLength), (' ' * (12 - $filledLength))
            [Console]::Write("`r" + $frame)
            Start-Sleep -Milliseconds 150
        }
        [Console]::WriteLine()
    }
    catch { } # Kein Fehler in einer optischen Funktion darf den Kampf stoppen.
}

# Reale HP-Differenz nach der Aktion, kein fiktiver Schaden.
function Show-HealthTransition {
    param([string]$Label, [int]$Previous, [int]$Current, [int]$Maximum)
    if ($Previous -eq $Current -or -not (Test-ConsoleAnimation)) { return }
    try {
        $width = Get-DisplayWidth
        if ($width -lt 35) { return }
        for ($frameIndex = 1; $frameIndex -le 5; $frameIndex++) {
            $displayValue = [int][Math]::Round($Previous + ($Current - $Previous) * $frameIndex / 5.0)
            $frame = Format-HealthBar $Label $displayValue $Maximum
            if ($frame.Length -gt $width) { return }
            [Console]::Write("`r" + $frame.PadRight($width))
            Start-Sleep -Milliseconds 105
        }
        [Console]::WriteLine()
        Start-Sleep -Milliseconds 250
    }
    catch { }
}

# Die Formation bewegt sich als optische Rückmeldung eines gültigen Spielzugs.
# Die Animation ist unabhängig von Angriffswert, Zufall und Kampfergebnis.
function Show-TrainActionAnimation($Train) {
    if (-not (Test-ConsoleAnimation)) { return }
    try {
        $displayWidth = Get-DisplayWidth
        if ($displayWidth -lt 42) { return }
        $artLines = @(Format-TrainArt -Train $Train -MaxWidth ($displayWidth - 10) -Compact)
        # Lange Züge bleiben in der normalen Übersicht vollständig sichtbar.
        if ($artLines.Count -ne 1) { return }
        $artLine = [string]$artLines[0]
        for ($movementStep = 0; $movementStep -le 3; $movementStep++) {
            $frame = (' ' * ($movementStep * 2)) + $artLine
            [Console]::Write("`r" + $frame.PadRight($displayWidth))
            Start-Sleep -Milliseconds 125
        }
        [Console]::WriteLine()
    }
    catch { }
}
