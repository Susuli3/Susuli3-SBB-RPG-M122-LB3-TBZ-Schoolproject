#requires -Version 7.6
function Run-VisualTests {
    Show-Subsection 'NATIVE PS7 VISUALISIERUNG'
    $projectRoot = Split-Path -Parent $PSScriptRoot
    foreach ($spriteFile in Get-ChildItem -LiteralPath (Join-Path $projectRoot 'Assets/Sprites/Zuege') -Filter '*.txt' -File) {
        $rows = @(Get-Content -LiteralPath $spriteFile.FullName -Encoding utf8)
        Assert-True ($rows.Count -eq 5 -and @($rows | Where-Object { $_ -notmatch '^[.DBWRKHX]{15}$' }).Count -eq 0) ('Farbmaske: ' + $spriteFile.Name)
    }
    foreach ($spriteFile in Get-ChildItem -LiteralPath (Join-Path $projectRoot 'Assets/Sprites/Kompakt') -Filter '*.txt' -File) {
        $rows = @(Get-Content -LiteralPath $spriteFile.FullName -Encoding utf8)
        Assert-True ($rows.Count -eq 3 -and @($rows | Where-Object { $_ -notmatch '^[.DBWRKHX]{9}$' }).Count -eq 0) ('Kompaktmaske: ' + $spriteFile.Name)
    }
    $theme = Join-Path $projectRoot 'Assets/Themes/Standard.json'
    Assert-True (Test-Json -Path $theme -SchemaFile ([IO.Path]::ChangeExtension($theme,'.schema.json')) -ErrorAction Stop) 'Farbschema'
    $timelines = & (Get-Module Anzeige) { $script:VisualAnimations }
    foreach ($id in 'Angriff','Heilung','Verteidigung','Entgleisung','Kontrolle','Bahnhof','Faehigkeit','Gegner') {
        $clip = $timelines[$id]
        Assert-True ($clip.Bewegung.Count -ge 2 -and $clip.Bewegung.Count -eq $clip.Effekt.Count) "Animationspaare: $id"
    }
    $sampleGame = New-Game (Get-OfflineRoute)
    $originalState = $sampleGame.Player | ConvertTo-Json -Depth 50 -Compress
    foreach ($screenWidth in @(25,40,79,100,120,160,200)) {
        foreach ($facingRight in @($false,$true)) {
            foreach ($compact in @($false,$true)) {
                $rows = @(Format-TrainArt -Train $sampleGame.Player -MaxWidth $screenWidth -Compact:$compact -FacingRight:$facingRight)
                Assert-True (@($rows | Where-Object { $_.Length -gt $screenWidth }).Count -eq 0) ('Spritebreite: ' + $screenWidth)
            }
        }
    }
    Assert-True (($sampleGame.Player | ConvertTo-Json -Depth 50 -Compress) -ceq $originalState) 'Renderer verändert keine Zugwerte'
    $sampleGame.Player.Wagons[0].Derailed = $true
    $compactLeft = (Format-TrainArt -Train $sampleGame.Player -MaxWidth 120 -Compact) -join ' '
    $compactRight = (Format-TrainArt -Train $sampleGame.Player -MaxWidth 120 -Compact -FacingRight) -join ' '
    Assert-True ($compactLeft -match '<LOK.*1:XX' -and $compactRight -match '1:XX.*LOK>') 'Wagennummern bleiben bei Fahrtrichtung und Entgleisung erhalten'
    # Auch mit gemeinsamem Wagenbild müssen alle sieben logischen Typen rendern.
    $micro = & (Get-Module Anzeige) {
        foreach ($name in 'LokLinks','LokRechts','ErsteKlasse','ZweiteKlasse','Restaurant','Doppelstock','Entgleist') {
            $rows = @(Format-VisualSprite -Name $name -Role 'Spieler' -Micro)
            $rows.Count -eq 3 -and @($rows | Where-Object { $_.Length -ne 6 }).Count -eq 0
        }
    }
    Assert-True ($micro.Count -eq 7 -and $micro -notcontains $false) 'Alle sieben Mikrotypen verwenden gültige Masken'
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $projectRoot 'Assets/ASCII'))) 'Keine ASCII-Zeichnungen im Spiel'
    Assert-True ($null -eq (Get-Command Action-Derail -ErrorAction SilentlyContinue)) 'Keine direkte Entgleisungsaktion'
    foreach ($sceneFile in Get-ChildItem -LiteralPath (Join-Path $projectRoot 'Assets/Sprites/Umgebung') -Filter '*.txt') {
        $sceneRows = @(Get-Content -LiteralPath $sceneFile.FullName -Encoding utf8)
        Assert-True (@($sceneRows | Where-Object { $_.Length -ne $sceneRows[0].Length -or $_ -notmatch '^[.DBWRKHXSMNPY]+$' }).Count -eq 0) ('Szenenmaske: ' + $sceneFile.Name)
    }
    $sampleGame.Battle = [pscustomobject]@{ Enemy = $sampleGame.Player }
    foreach ($roll in @(22,23,24)) {
        Assert-True ((Select-EnemyAction $sampleGame $roll) -eq 'Attack') 'Gegner verwendet keinen direkten Entgleisungsangriff'
    }
    $sampleGame.Battle = $null
    $miniLines = @(Format-TrainArt -Train $sampleGame.Player -MaxWidth 80 -Mini)
    Assert-True ($miniLines.Count -eq 4) 'Startzug als dreizeilige Sprite-Zeichnung mit Nummernzeile'
    $coloredLine = "`e[38;2;10;20;30mSpieler`e[0m"
    $columns = @(Format-CuiColumns -Left @($coloredLine) -Right @('Gegner') -MaxWidth 100)
    $plainLine = [regex]::Replace($columns[0], '\x1b\[[0-9;]*m','')
    Assert-True ($columns.Count -eq 1 -and $plainLine.Length -le 100 -and $plainLine -match 'Spieler.*Gegner') 'ANSI zählt nicht zur Spaltenbreite'
    # Nur die Fensteradapter für Spiel und Windows-Start dürfen C# enthalten.
    $windowRoot = (Resolve-Path (Join-Path $projectRoot 'Module/Anzeige/Fenster')).Path + [IO.Path]::DirectorySeparatorChar
    $outside = @(Get-ChildItem -LiteralPath $projectRoot -Recurse -File -Filter '*.cs' |
        Where-Object { -not $_.FullName.StartsWith($windowRoot, [StringComparison]::OrdinalIgnoreCase) })
    Assert-True ($outside.Count -eq 0) 'C# bleibt auf die Fensteradapter beschränkt'
    # Geschlossene Rahmen benötigen zwei zusätzliche Zeilen. Die Breite bleibt exakt.
    $displayModule = Get-Module -Name Anzeige | Select-Object -First 1
    $cardResults = & $displayModule {
        $cards = @(
            [pscustomobject]@{ Lines = @('Erste Karte', 'Fortsetzung') }
            [pscustomobject]@{ Lines = @('Zweite Karte', 'Noch eine Zeile') }
            [pscustomobject]@{ Lines = @('Dritte Karte') }
        )
        $lines = @(Format-CuiCardGrid -Cards $cards -ColumnWidth 20 -ColumnCount 3 -MaxWidth 66 -Compact)
        $selected = @(Format-CuiCardGrid -Cards $cards -ColumnWidth 20 -ColumnCount 3 -MaxWidth 66 -Compact -SelectedIndex 2)
        $plain = @($lines | ForEach-Object { Remove-CuiStyle $_ })
        $focused = @($selected | ForEach-Object { Remove-CuiStyle $_ })
        $layout = [pscustomobject]@{ Cards = $cards; Width = 20; Columns = 3; Compact = $true; Centered = $false; MaxWidth = 66 }
        $entry = [pscustomobject]@{ Layout = $layout; PageRow = 1; Column = 2; Height = 4 }
        $page = @('Kopf') + $lines + @('Fuss')
        $focusedPage = @(Get-FocusedMenuPage -Page $page -Entry $entry -Margin 0)
        $smallCard = @([pscustomobject]@{ Lines = @('Ein langer Menütext') })
        $smallLines = @(Format-CuiCardGrid -Cards $smallCard -ColumnWidth 16 -ColumnCount 1 -MaxWidth 16 -Compact -SelectedIndex 0)
        $smallPlain = @($smallLines | ForEach-Object { Remove-CuiStyle $_ })
        [pscustomobject]@{
            SmallCardCorrect = ($smallPlain.Count -eq 4 -and $smallPlain[1].StartsWith('║▶ ') -and $smallPlain[2].StartsWith('║  ') -and @($smallPlain | Where-Object { $_.Length -ne 16 }).Count -eq 0)
            Widths = @(foreach ($line in ($lines + $selected)) { Get-CuiTextWidth $line })
            RowCount = $lines.Count
            LastCell = $plain[2].Substring(46)
            FocusCorrect = ($focused[0].Substring(46) -eq ('╔' + ('═' * 18) + '╗') -and $focused[1].Substring(46).StartsWith('║▶ ') -and $focused[3].Substring(46) -eq ('╚' + ('═' * 18) + '╝'))
            OtherCardsUnchanged = ($plain[1].Substring(0,46) -ceq $focused[1].Substring(0,46))
            PageCorrect = ($focusedPage.Count -eq $page.Count -and $focusedPage[0] -eq 'Kopf' -and $focusedPage[-1] -eq 'Fuss' -and (Remove-CuiStyle $focusedPage[2]) -eq $focused[1])
            ScrollDown = Get-MenuViewportStart -CurrentStart 0 -CardTop 40 -CardHeight 5 -VisibleRows 20 -PageLength 60
            ScrollUp = Get-MenuViewportStart -CurrentStart 25 -CardTop 2 -CardHeight 5 -VisibleRows 20 -PageLength 60
        }
    }
    Assert-True ($cardResults.RowCount -eq 4 -and $cardResults.Widths.Count -eq 8 -and @($cardResults.Widths | Where-Object { $_ -ne 66 }).Count -eq 0) 'Kartenbreite bleibt in jeder Zeile gleich, inklusive Rahmen'
    Assert-True ($cardResults.LastCell -eq ('│' + (' ' * 18) + '│')) 'Kurze Karte bleibt bis zum gemeinsamen unteren Rahmen geschlossen'
    Assert-True ($cardResults.FocusCorrect -and $cardResults.OtherCardsUnchanged) 'Doppelrahmen UND Pfeil markieren nur die ausgewählte Karte'
    Assert-True $cardResults.SmallCardCorrect 'Kleine Karte: Pfeil, geschlossener Rahmen und Textumbruch'
    Assert-True ($cardResults.PageCorrect -and $cardResults.ScrollDown -eq 25 -and $cardResults.ScrollUp -eq 2) 'Seitenmodell erhält Inhalt und scrollt zur Auswahl'

    # Nachbildung eines Shops mit einer gerade nicht mehr sichtbaren Kartenreihe.
    $viewportChecks = & $displayModule {
        $entries = @(
            [pscustomobject]@{ PageRow=3; Height=11 },
            [pscustomobject]@{ PageRow=16; Height=7 },
            [pscustomobject]@{ PageRow=25; Height=7 },
            [pscustomobject]@{ PageRow=34; Height=3 }
        )
        $first = Get-MenuViewportRange -Entries $entries -Entry $entries[0] -CurrentStart 0 -VisibleRows 29 -PageLength 37
        $last = Get-MenuViewportRange -Entries $entries -Entry $entries[2] -CurrentStart 0 -VisibleRows 29 -PageLength 37
        return ($first.End -eq 25 -and $last.Start -le 25 -and $last.End -ge 32 -and
            (Get-ProductColumnCount 162 5) -eq 5 -and (Get-ProductColumnCount 120 5) -eq 3 -and
            (Get-ProductColumnCount 70 5) -eq 2)
    }
    Assert-True $viewportChecks 'Shop: vollständige Kartenreihen, Fusszeile und adaptive Spalten'

    # Wagen umpositionieren: dieselben Wagenkarten, gleiche Reihenfolge, keine Zustandsänderung.
    $wagonSelectionState = $sampleGame.Player | ConvertTo-Json -Depth 50 -Compress
    $wagonSelectionResults = & $displayModule {
        param($Train)
        $checks = @(foreach ($columnWidth in @(24,32,40,55)) {
            $cards = @(Get-WagonSelectionCards -Wagons @($Train.Wagons) -ColumnWidth $columnWidth)
            $expectedKeys = @(for ($wagonIndex = 0; $wagonIndex -lt $Train.Wagons.Count; $wagonIndex++) { [string]($wagonIndex + 1) })
            $lines = @(Format-CuiCardGrid -Cards $cards -ColumnWidth $columnWidth -ColumnCount 1 -MaxWidth $columnWidth -Compact -SelectedIndex 0)
            ($cards.Count -eq $Train.Wagons.Count -and
                ($cards.Key -join ',') -eq ($expectedKeys -join ',') -and
                @($lines | Where-Object { (Get-CuiTextWidth $_) -ne $columnWidth }).Count -eq 0 -and
                (Remove-CuiStyle $lines[1]).StartsWith('║▶ '))
        })
        return (@($checks | Where-Object { -not $_ }).Count -eq 0)
    } $sampleGame.Player
    Assert-True $wagonSelectionResults 'Wagenauswahl: alte Reihenfolge, vollständiger Rahmen und Pfeil bei unterschiedlichen Breiten'
    Assert-True (($sampleGame.Player | ConvertTo-Json -Depth 50 -Compress) -ceq $wagonSelectionState) 'Wagenauswahl verändert die Zugformation nicht'

    $battleModule = Get-Module -Name Ablauf | Select-Object -First 1
    $sampleGame.Player.Inspector = $false
    $sampleGame.StationUnlocked = $false
    $menuStateBefore = $sampleGame | ConvertTo-Json -Depth 50 -Compress
    $menuResults = & $battleModule {
        param($Game)
        $basicMenu = Get-BattleMenu $Game 'Basic'
        $specialMenu = Get-BattleMenu $Game 'Special'
        $stationMenu = Get-BattleMenu $Game 'Station'
        [pscustomobject]@{
            BasicKeys = ($basicMenu.Keys -join ',')
            BasicActions = (($basicMenu.Values | ForEach-Object { $_.Action }) -join ',')
            SpecialKeys = ($specialMenu.Keys -join ',')
            SpecialActions = (($specialMenu.Values | ForEach-Object { $_.Action }) -join ',')
            StationKeys = ($stationMenu.Keys -join ',')
            StationActions = (($stationMenu.Values | ForEach-Object { $_.Action }) -join ',')
        }
    } $sampleGame
    Assert-True ($menuResults.BasicKeys -eq '1,2,3,4,5,6,H,0' -and $menuResults.BasicActions -eq 'Attack,Defend,Eat,Special,Details,SaveExit,Help,Retreat') 'Grundmenü: fortlaufende Tasten und korrekte Aktionen'
    Assert-True ($menuResults.SpecialKeys -eq '1,2,3,4,H,0' -and $menuResults.SpecialActions -eq 'Inspect,Chaos,VIP,Station,Help,Back') 'Spezialmenü: Fähigkeiten direkt anwählbar'
    Assert-True ($menuResults.StationKeys -eq '1,2,H,0' -and $menuResults.StationActions -eq 'StationPassengers,StationRepair,Help,Back') 'Bahnhofmenü: Auswahl und Zurück'
    Assert-True (($sampleGame | ConvertTo-Json -Depth 50 -Compress) -ceq $menuStateBefore) 'Menüerstellung verändert den Spielzustand nicht'
    $sampleGame.EventLog = @('Alter Rückzug')
    $sampleGame.Battle = [pscustomobject]@{ BattleLog = @() }
    Add-GameLog $sampleGame 'Neuer Kampf'
    Assert-True ($sampleGame.Battle.BattleLog.Count -eq 1 -and $sampleGame.Battle.BattleLog[0] -eq 'Neuer Kampf' -and $sampleGame.EventLog.Count -eq 2) 'Kampfmeldungen sind vom allgemeinen Verlauf getrennt'
    $navigationEntries = @(
        [pscustomobject]@{ Row = 0; Column = 0 },
        [pscustomobject]@{ Row = 0; Column = 1 },
        [pscustomobject]@{ Row = 0; Column = 2 },
        [pscustomobject]@{ Row = 1; Column = 0 },
        [pscustomobject]@{ Row = 1; Column = 1 }
    )
    Assert-True ((Get-NextMenuIndex $navigationEntries 0 'RightArrow') -eq 1) 'Fokus rechts'
    Assert-True ((Get-NextMenuIndex $navigationEntries 1 'DownArrow') -eq 4) 'Fokus unten gleiche Spalte'
    Assert-True ((Get-NextMenuIndex $navigationEntries 2 'DownArrow') -eq 4) 'Fokus unten nächste Spalte bei kurzer Zeile'
    Assert-True ((Get-NextMenuIndex $navigationEntries 4 'UpArrow') -eq 1) 'Fokus oben'
    Assert-True ((Get-NextMenuIndex $navigationEntries 0 'LeftArrow') -eq 0) 'Fokus bleibt an erster Position'
    $largeArt = @(Format-TrainArt -Train $sampleGame.Player -MaxWidth 40)
    Assert-True ($largeArt.Count -ge 6 -and $largeArt[0].Length -ge 15) 'Grosse Pixelmaske bleibt bei Umbruch erhalten'

}
