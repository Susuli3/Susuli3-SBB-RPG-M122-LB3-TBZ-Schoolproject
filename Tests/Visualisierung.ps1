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
    $sampleGame = New-Game (Offline-Route)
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
    Assert-True ($compactLeft.StartsWith('[<LOK]') -and $compactRight.EndsWith('[LOK>]') -and $compactLeft -match '\[1:XX\]' -and $compactRight -match '\[1:XX\]') 'Wagennummern bleiben bei Fahrtrichtung und Entgleisung erhalten'
    $miniLines = @(Format-TrainArt -Train $sampleGame.Player -MaxWidth 80 -Mini)
    Assert-True ($miniLines.Count -eq 4) 'Startzug als dreizeilige Sprite-Zeichnung mit Nummernzeile'
    $coloredLine = "`e[38;2;10;20;30mSpieler`e[0m"
    $columns = @(Format-CuiColumns -Left @($coloredLine) -Right @('Gegner') -MaxWidth 100)
    $plainLine = [regex]::Replace($columns[0], '\x1b\[[0-9;]*m','')
    Assert-True ($columns.Count -eq 1 -and $plainLine.Length -le 100 -and $plainLine -match 'Spieler.*Gegner') 'ANSI zählt nicht zur Spaltenbreite'
    Assert-True (@(Get-ChildItem -LiteralPath $projectRoot -Recurse -File -Filter '*.cs').Count -eq 0) 'Keine eigene C#-Implementierung'
}
