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
    foreach ($resource in @('Assets/Themes/Standard.json','Assets/Animationen/Kampf.json')) {
        $resourcePath = Join-Path $projectRoot $resource
        $schemaPath = [System.IO.Path]::ChangeExtension($resourcePath,'.schema.json')
        Assert-True (Test-Json -Path $resourcePath -SchemaFile $schemaPath -ErrorAction Stop) ('Visuelles Schema: ' + $resource)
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
    Assert-True (@(Get-ChildItem -LiteralPath (Join-Path $projectRoot 'Assets/Sprites/Mikro') -Filter '*.txt').Count -eq 7) 'Sieben Mikro-Pixelmasken vorhanden'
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
    Assert-True (@(Get-ChildItem -LiteralPath $projectRoot -Recurse -File -Filter '*.cs').Count -eq 0) 'Keine eigene C#-Implementierung'
    # Drei Spalten, unterschiedliche Kartenhöhen: kein farbiger Leerbereich rechts.
    $displayModule = Get-Module -Name Anzeige | Select-Object -First 1
    $cardResults = & $displayModule {
        $cards = @(
            [pscustomobject]@{ Lines = @('Erste Karte', 'Fortsetzung') }
            [pscustomobject]@{ Lines = @('Zweite Karte', 'Noch eine Zeile') }
            [pscustomobject]@{ Lines = @('Dritte Karte') }
        )
        $lines = @(Format-CuiCardGrid -Cards $cards -ColumnWidth 20 -ColumnCount 3 -MaxWidth 66 -Compact)
        [pscustomobject]@{
            Widths = @(foreach ($line in $lines) { Get-CuiTextWidth $line })
            LastCell = (Remove-CuiStyle $lines[1]).Substring(46)
            EmptyCellUnstyled = $lines[1].EndsWith(' ' * 20)
        }
    }
    Assert-True ($cardResults.Widths.Count -eq 2 -and @($cardResults.Widths | Where-Object { $_ -ne 66 }).Count -eq 0) 'Kartenbreite bleibt in jeder Zeile gleich'
    Assert-True ($cardResults.LastCell -eq (' ' * 20) -and $cardResults.EmptyCellUnstyled) 'Leere Kartenfortsetzung erhält keinen Hintergrund'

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
