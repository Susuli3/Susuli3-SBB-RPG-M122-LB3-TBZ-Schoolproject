#requires -Version 7.6
# Lädt die visuellen Ressourcen, ohne Spiellogik oder Spielstände zu berühren.
function Import-VisualDemoAssets {
    param([string]$ProjectRoot)

    $assetDirectory = Join-Path $ProjectRoot 'Assets'
    $theme = Get-Content -LiteralPath (Join-Path $assetDirectory 'Themes/Standard.json') -Raw | ConvertFrom-Json -AsHashtable
    foreach ($colour in $theme.Values) {
        if ($colour -notmatch '^#[0-9A-Fa-f]{6}$') { throw 'Ungültige RGB-Farbe im visuellen Theme.' }
    }
    $sprites = @{}
    foreach ($spriteFile in Get-ChildItem -LiteralPath (Join-Path $assetDirectory 'ASCII/Zuege') -Filter '*.txt' -File) {
        $spriteLines = @(Get-Content -LiteralPath $spriteFile.FullName -Encoding utf8)
        if ($spriteLines.Count -ne 5 -or @($spriteLines | Where-Object { $_.Length -ne 15 }).Count -ne 0) {
            throw ('Ungültiges Format der Zugzeichnung: ' + $spriteFile.Name)
        }
        $sprites[$spriteFile.BaseName] = $spriteLines
    }
    foreach ($spriteName in @('LokRechts','LokLinks','ErsteKlasse','ZweiteKlasse','Restaurant','Doppelstock','Entgleist')) {
        if (-not $sprites.ContainsKey($spriteName)) { throw ('Zugzeichnung fehlt: ' + $spriteName) }
    }
    $animations = Get-Content -LiteralPath (Join-Path $assetDirectory 'Animationen/Kampf.json') -Raw | ConvertFrom-Json -AsHashtable
    return @{ Theme = $theme; Sprites = $sprites; Animationen = $animations }
}
