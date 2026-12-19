#requires -Version 7.6
# Animationen sind reine Ausgabe. Keine Spielwerte, keine Zufallszahlen.
function Test-ConsoleAnimation {
    if ($env:SBB_JRPG_ANIMATIONS -eq '0' -or $script:Prefs.Animations -eq 'Aus' -or $script:Prefs.Reduced -eq 'Ein') { return $false }
    if ($script:DisplaySession.Active -eq 'Avalonia') { return (Test-CuiAnsiSupport) }
    try {
        return (-not [Console]::IsOutputRedirected -and -not [Console]::IsInputRedirected -and
            $Host.UI.SupportsVirtualTerminal -and (Get-DisplayWidth) -ge 35 -and (Get-DisplayHeight) -ge 12)
    }
    catch { return $false }
}

# Ein Frame-Bereich wird einmal ausgegeben, danach nur dieser Bereich überschrieben.
# Bei Grössenänderung wird die Animation beendet; die nächste Ansicht berechnet sich neu.
function Show-CuiAnimationFrames {
    param([object[]]$Frames, [int]$DurationMilliseconds)
    if (-not (Test-ConsoleAnimation) -or $Frames.Count -eq 0) { return }
    $initialWidth = Get-DisplayWidth
    $initialHeight = Get-DisplayHeight
    $rowCount = @($Frames[0].Lines).Count
    if ($rowCount -ge $initialHeight) { return }
    $DurationMilliseconds = [int]($DurationMilliseconds * 100 / [int]($script:Prefs.Speed -split ' ')[0])
    $frameDelay = [Math]::Max(20,[int]($DurationMilliseconds / $Frames.Count))
    try {
        # Keine Cursor-Hide-Zustände, die bei Abbruch in der Konsole hängen bleiben.
        for ($frameIndex = 0; $frameIndex -lt $Frames.Count; $frameIndex++) {
            if ((Get-DisplayWidth) -ne $initialWidth -or (Get-DisplayHeight) -ne $initialHeight) { break }
            $lines = @($Frames[$frameIndex].Lines)
            if ($lines.Count -ne $rowCount) { break }
            if (@($lines | Where-Object { (Get-CuiTextWidth $_) -gt $initialWidth }).Count -gt 0) { break }
            # Erst nach der Komposition schreiben. Keine halben Bilder beim Neuaufbau.
            $frame = [Text.StringBuilder]::new()
            if ($frameIndex -gt 0) { [void]$frame.Append("`e[${rowCount}A") }
            foreach ($line in $lines) {
                $offset = Get-CuiMargin
                [void]$frame.Append("`r`e[2K" + (' ' * $offset) + $line + "`n")
            }
            Write-JrpgRaw ($frame.ToString()) -Frame
            Start-Sleep -Milliseconds $frameDelay
        }
    }
    catch { Write-Verbose ('Konsolenfunktion nicht verfügbar: ' + $_.Exception.Message) } # Anzeige darf einen bereits gespeicherten Spielzug nicht unterbrechen.
}

function Show-ConsolePulse([string]$Label = (Get-GameText 'Konsole.Aktion')) {
    if (-not (Test-ConsoleAnimation)) { return }
    $labelWidth = [Math]::Max(1, (Get-DisplayWidth) - 20)
    $shortLabel = if ($Label.Length -gt $labelWidth) { $Label.Substring(0,$labelWidth) } else { $Label }
    $frames = @(for ($animationStep = 1; $animationStep -le 4; $animationStep++) {
        $bar = Format-CuiAccent (('█' * ($animationStep * 3)) + ('░' * (12 - $animationStep * 3))) 'Warnung'
        [pscustomobject]@{ Lines = @("  $shortLabel [$bar]") }
    })
    Show-CuiAnimationFrames $frames 600
}

function Show-HealthTransition {
    param([string]$Label, [int]$Previous, [int]$Current, [int]$Maximum)
    if ($script:Prefs.Combat -eq 'Aus' -or $Previous -eq $Current -or -not (Test-ConsoleAnimation)) { return }
    $difference = $Current - $Previous
    $role = if ($difference -gt 0) { 'Heilung' } else { 'Schaden' }
    $deltaText = if ($script:Prefs.Damage -eq 'Aus') { '' } elseif ($difference -gt 0) { "+$difference HP" } else { "$difference HP" }
    $frames = @(for ($frameIndex = 0; $frameIndex -le 5; $frameIndex++) {
        $displayValue = [int][Math]::Round($Previous + $difference * $frameIndex / 5.0)
        [pscustomobject]@{ Lines = @((Format-CuiAccent "$Label  $deltaText" $role), (Format-HealthBar 'HP' $displayValue $Maximum -Styled)) }
    })
    Show-CuiAnimationFrames $frames 650
}

# Der Aufrufer kennt die gültige Aktion. Keine Simulation eines falschen Angriffs.
function Show-TrainActionAnimation {
    param($Train, [string]$Action = '1', [switch]$Enemy, [switch]$Derailment)
    if (-not (Test-ConsoleAnimation)) { return }
    if ($script:Prefs.Combat -eq 'Aus') { return }
    $animationName = if ($Derailment) { 'Entgleisung' } elseif ($Enemy) { 'Gegner' } else {
        switch ($Action) {
            'Attack' { 'Angriff' }; 'Inspect' { 'Kontrolle' }; 'Eat' { 'Heilung' }
            'StationPassengers' { 'Bahnhof' }; 'StationRepair' { 'Bahnhof' }
            'Defend' { 'Verteidigung' }; 'Chaos' { 'Faehigkeit' }; 'VIP' { 'Faehigkeit' }
            '4' { 'Heilung' }; '6' { 'Verteidigung' }; default { 'Angriff' }
        }
    }
    $definition = $script:VisualAnimations[$animationName]
    $role = switch ($animationName) {
        'Heilung' { 'Heilung' }; 'Verteidigung' { 'Auswahl' }; 'Gegner' { 'Gegner' }; 'Entgleisung' { 'Schaden' }; default { 'Warnung' }
    }
    $label = Get-GameText "Visual.Animation$animationName"
    $displayWidth = Get-DisplayWidth
    $artWidth = $displayWidth - 7
    $artLines = @(Format-TrainArt -Train $Train -MaxWidth $artWidth -Compact:(Test-CompactTrainArt $Train $artWidth (Get-DisplayHeight)) -Styled -Mini:($artWidth -lt 32) -FacingRight:(-not $Enemy) -Enemy:$Enemy)
    $frames = @(for ($frameIndex = 0; $frameIndex -lt @($definition.Bewegung).Count; $frameIndex++) {
        $offset = [int]$definition.Bewegung[$frameIndex]
        $effect = [string]$definition.Effekt[$frameIndex]
        $frameLines = @((Format-CuiAccent "  $label  $effect" $role))
        foreach ($artLine in $artLines) { $frameLines += (' ' * $offset) + $artLine }
        [pscustomobject]@{ Lines = $frameLines }
    })
    $duration = [int]$definition.DauerMillisekunden
    if ($script:Prefs.Combat -eq 'Kurz' -and $frames.Count -gt 2) {
        $frames = @($frames[0], $frames[[int][Math]::Floor($frames.Count / 2)], $frames[-1])
        $duration = [int]($duration / 2)
    }
    Show-CuiAnimationFrames $frames $duration
}
