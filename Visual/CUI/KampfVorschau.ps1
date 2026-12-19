#requires -Version 7.6
# Experimenteller Bildschirm. Alle Werte sind Vorschauwerte, keine Spielstände.

function Show-VisualDemoPanel {
    param($Screen, $Theme, [int]$Column, [int]$Row, [int]$Width, [int]$Height, [string]$Title)
    if ($Width -lt 3 -or $Height -lt 3) { return }
    for ($line = 0; $line -lt $Height; $line++) {
        $Screen.Fill($Column, $Row + $line, $Width, $Theme.Text, $Theme.Panel)
    }
    $border = '+' + ('-' * ($Width - 2)) + '+'
    $Screen.Write($Column, $Row, $border, $Theme.Linie, $Theme.Panel)
    $Screen.Write($Column, $Row + $Height - 1, $border, $Theme.Linie, $Theme.Panel)
    for ($line = 1; $line -lt $Height - 1; $line++) {
        $Screen.Write($Column, $Row + $line, '|', $Theme.Linie, $Theme.Panel)
        $Screen.Write($Column + $Width - 1, $Row + $line, '|', $Theme.Linie, $Theme.Panel)
    }
    $Screen.Write($Column + 2, $Row, (' ' + $Title + ' '), $Theme.Auswahl, $Theme.Panel)
}

function Show-VisualDemoSprite {
    param($Screen, $Assets, [string]$SpriteName, [int]$Column, [int]$Row, [string]$BodyColour)
    $theme = $Assets.Theme
    $sprite = $Assets.Sprites[$SpriteName]
    for ($spriteRow = 0; $spriteRow -lt $sprite.Count; $spriteRow++) {
        for ($spriteColumn = 0; $spriteColumn -lt $sprite[$spriteRow].Length; $spriteColumn++) {
            $glyph = [string]$sprite[$spriteRow][$spriteColumn]
            $colour = $BodyColour
            if ($glyph -eq ' ') { continue }
            if ($glyph -in @('[',']','+')) { $colour = $theme.Fenster }
            elseif ($glyph -in @('O','o','x') -or $spriteRow -eq 4) { $colour = $theme.Raeder }
            elseif ($glyph -in @('=','_') -and $spriteRow -lt 2) { $colour = $theme.Dach }
            $Screen.Write($Column + $spriteColumn, $Row + $spriteRow, $glyph, $colour, $theme.Hintergrund)
        }
    }
}

function Show-VisualDemoHealth {
    param($Screen, $Theme, [int]$Column, [int]$Row, [int]$Width, [string]$Label, [int]$Health)
    $barWidth = [Math]::Max(1, $Width - 2)
    $filled = [int][Math]::Round($barWidth * [Math]::Clamp($Health, 0, 100) / 100.0)
    $barColour = if ($Health -le 25) { $Theme.Schaden } elseif ($Health -le 50) { $Theme.Warnung } else { $Theme.Gesundheit }
    $Screen.Write($Column, $Row, ('{0}: {1}/100 HP' -f $Label,$Health), $Theme.Text, $Theme.Hintergrund)
    $Screen.Fill($Column, $Row + 1, $barWidth, $Theme.Text, $Theme.Panel)
    $Screen.Fill($Column, $Row + 1, $filled, $Theme.Text, $barColour)
}

function Show-VisualDemoCombatFrame {
    param($Screen, $Assets, $State, [double]$Now)
    $theme = $Assets.Theme
    $width = $Screen.Width
    $height = $Screen.Height
    if ($width -lt 78 -or $height -lt 25) {
        $Screen.Write(1, 1, 'SBB JRPG - Visuelle Vorschau', $theme.Titel, $theme.Hintergrund)
        $Screen.Write(1, 3, 'Bitte Terminal vergrössern (80 x 26).', $theme.Text, $theme.Hintergrund)
        $Screen.Write(1, 5, '[Q] Beenden', $theme.Auswahl, $theme.Hintergrund)
        return
    }

    $Screen.Fill(0, 0, $width, $theme.Text, $theme.Panel)
    $Screen.Write(2, 0, 'SBB JRPG / KAMPF', $theme.Titel, $theme.Panel)
    $Screen.Write($width - 32, 0, 'VISUELLE VORSCHAU | KEIN SAVE', $theme.NebenText, $theme.Panel)
    $Screen.Write(2, 2, 'Zürich HB --> Bern  |  Nächster Halt: Olten', $theme.Text, $theme.Hintergrund)
    $Screen.Write($width - 13, 2, ('Runde {0}' -f $State.Runde), $theme.Warnung, $theme.Hintergrund)

    $middle = [int][Math]::Floor($width / 2)
    $formationCount = if ($width -ge 110) { 3 } else { 2 }
    $leftColumn = 2
    $rightColumn = $width - 2 - $formationCount * 15
    $movement = 0
    $visiblePlayerHealth = $State.SpielerHP
    $visibleEnemyHealth = $State.GegnerHP
    $effect = ''
    if ($State.Animation) {
        $animation = $Assets.Animationen[$State.Animation]
        $progress = [Math]::Clamp(($Now - $State.StartMillisekunden) / $animation.DauerMillisekunden, 0.0, 1.0)
        $frameIndex = [Math]::Min($animation.Bewegung.Count - 1, [int][Math]::Floor($progress * $animation.Bewegung.Count))
        $movement = [int]$animation.Bewegung[$frameIndex]
        if ($State.Animation -eq 'Angriff') {
            $visibleEnemyHealth = [int][Math]::Round($State.VorherHP + ($State.GegnerHP - $State.VorherHP) * $progress)
            $effect = ('-{0}' -f ($State.VorherHP - $State.GegnerHP))
        } else {
            $visiblePlayerHealth = [int][Math]::Round($State.VorherHP + ($State.SpielerHP - $State.VorherHP) * $progress)
            $effect = ('+{0}' -f ($State.SpielerHP - $State.VorherHP))
        }
        if ($progress -ge 1) { $State.Animation = ''; $effect = ''; $movement = 0 }
    }

    $Screen.Write(2, 4, 'DEIN ZUG', $theme.Auswahl, $theme.Hintergrund)
    $Screen.Write($rightColumn, 4, 'GEGNER', $theme.Schaden, $theme.Hintergrund)
    if ($formationCount -eq 3) {
        Show-VisualDemoSprite $Screen $Assets 'Restaurant' ($leftColumn + $movement) 6 $theme.Restaurant
        Show-VisualDemoSprite $Screen $Assets 'Doppelstock' ($leftColumn + $movement + 15) 6 $theme.ZweiteKlasse
    } else {
        Show-VisualDemoSprite $Screen $Assets 'Doppelstock' ($leftColumn + $movement) 6 $theme.ZweiteKlasse
    }
    Show-VisualDemoSprite $Screen $Assets 'LokRechts' ($leftColumn + $movement + ($formationCount - 1) * 15) 6 $theme.Spieler
    Show-VisualDemoSprite $Screen $Assets 'LokLinks' $rightColumn 6 $theme.Gegner
    Show-VisualDemoSprite $Screen $Assets 'ErsteKlasse' ($rightColumn + 15) 6 $theme.ErsteKlasse
    if ($formationCount -eq 3) {
        $enemyWagon = if ($State.Entgleist) { 'Entgleist' } else { 'ZweiteKlasse' }
        Show-VisualDemoSprite $Screen $Assets $enemyWagon ($rightColumn + 30) 6 $theme.Gegner
    } elseif ($State.Entgleist) {
        Show-VisualDemoSprite $Screen $Assets 'Entgleist' ($rightColumn + 15) 6 $theme.Gegner
    }
    $Screen.Write($middle - 1, 8, 'VS', $theme.Warnung, $theme.Hintergrund)
    $Screen.Write(1, 11, ('=' * ($width - 2)), $theme.Schiene, $theme.Hintergrund)
    if ($effect) {
        $effectColumn = if ($State.Animation -eq 'Angriff') { $rightColumn + 2 } else { $leftColumn + 2 }
        $effectColour = if ($State.Animation -eq 'Angriff') { $theme.Schaden } else { $theme.Gesundheit }
        $Screen.Write($effectColumn, 5, $effect, $effectColour, $theme.Hintergrund)
    }
    Show-VisualDemoHealth $Screen $theme 2 12 ($middle - 4) 'Dein Zug' $visiblePlayerHealth
    Show-VisualDemoHealth $Screen $theme ($middle + 2) 12 ($width - $middle - 4) 'Gegner' $visibleEnemyHealth
    $panelHeight = $height - 16
    Show-VisualDemoPanel $Screen $theme 1 15 ($middle - 2) $panelHeight 'Aktionen'
    Show-VisualDemoPanel $Screen $theme ($middle + 1) 15 ($width - $middle - 2) $panelHeight 'Kampfverlauf'
    $Screen.Write(3, 16, '[1] Angriff zeigen', $theme.Auswahl, $theme.AuswahlHintergrund)
    $Screen.Write(3, 17, '[4] Heilung zeigen', $theme.Gesundheit, $theme.Panel)
    $Screen.Write(3, 18, '[D] Entgleisung anzeigen', $theme.Warnung, $theme.Panel)
    $Screen.Write(3, 19, '[R] Vorschau zurücksetzen', $theme.Text, $theme.Panel)
    $Screen.Write(3, 20, '[Q] Beenden', $theme.NebenText, $theme.Panel)
    $Screen.Write($middle + 3, 16, $State.Meldung, $theme.Text, $theme.Panel)
    $Screen.Write($middle + 3, 18, 'Farben: 1. / 2. Klasse / Rest.', $theme.NebenText, $theme.Panel)
    $Screen.Write($middle + 3, 20, 'Live-Layout: Fenster vergrössern', $theme.Auswahl, $theme.Panel)
    $Screen.Write(2, $height - 1, 'C# Zeichenraster | PS7 Steuerung | ASCII + RGB', $theme.NebenText, $theme.Hintergrund)
}

function Start-VisualDemo {
    param([string]$ProjectRoot)
    if ([Console]::IsInputRedirected -or [Console]::IsOutputRedirected -or -not $Host.UI.SupportsVirtualTerminal -or $env:NO_COLOR -or $env:SBB_JRPG_NO_COLOR -eq '1') {
        throw 'Die visuelle Vorschau benötigt ein interaktives ANSI-Terminal mit aktivierten Farben.'
    }
    . (Join-Path $PSScriptRoot 'VisualAssets.ps1')
    $assets = Import-VisualDemoAssets $ProjectRoot
    if (-not ('SbbJrpg.Visual.Framebuffer' -as [type])) {
        Add-Type -Path (Join-Path $PSScriptRoot 'Framebuffer.cs') -ErrorAction Stop
    }
    $screen = [SbbJrpg.Visual.Framebuffer]::new()
    $clock = [System.Diagnostics.Stopwatch]::StartNew()
    $state = @{ SpielerHP = 64; GegnerHP = 100; Runde = 1; Entgleist = $false; Animation = ''; VorherHP = 0; StartMillisekunden = 0; Meldung = 'Wähle eine Vorschauaktion.' }
    try {
        $screen.Open()
        $running = $true
        while ($running) {
            while ([Console]::KeyAvailable) {
                $key = [Console]::ReadKey($true).KeyChar.ToString().ToUpperInvariant()
                if ($key -eq 'Q') { $running = $false; break }
                if ($key -eq 'R') {
                    $state.SpielerHP = 64; $state.GegnerHP = 100; $state.Runde = 1
                    $state.Entgleist = $false; $state.Animation = ''; $state.Meldung = 'Vorschau zurückgesetzt.'
                }
                if ($state.Animation) { continue }
                switch ($key) {
                    '1' {
                        $state.VorherHP = $state.GegnerHP
                        $state.GegnerHP = [Math]::Max(0, $state.GegnerHP - 26)
                        $state.Animation = 'Angriff'; $state.Runde++
                        $state.Meldung = ('Schaden: {0} HP' -f ($state.VorherHP - $state.GegnerHP))
                    }
                    '4' {
                        $state.VorherHP = $state.SpielerHP
                        $state.SpielerHP = [Math]::Min(100, $state.SpielerHP + 18)
                        $state.Animation = 'Heilung'
                        $state.Meldung = ('Heilung: {0} HP' -f ($state.SpielerHP - $state.VorherHP))
                    }
                    'D' { $state.Entgleist = -not $state.Entgleist; $state.Meldung = 'Wagenzustand geändert.' }
                }
                if ($state.Animation) { $state.StartMillisekunden = $clock.Elapsed.TotalMilliseconds }
            }
            if (-not $running) { break }
            # Eine Zeile und Spalte frei lassen, um unbeabsichtigtes Scrollen zu vermeiden.
            $displayWidth = [Math]::Max(1, [Console]::WindowWidth - 1)
            $displayHeight = [Math]::Max(1, [Console]::WindowHeight - 1)
            $screen.Begin($displayWidth, $displayHeight, $assets.Theme.Text, $assets.Theme.Hintergrund)
            Show-VisualDemoCombatFrame $screen $assets $state $clock.Elapsed.TotalMilliseconds
            $screen.Present()
            Start-Sleep -Milliseconds 40
        }
    }
    finally { $screen.Dispose() }
}
