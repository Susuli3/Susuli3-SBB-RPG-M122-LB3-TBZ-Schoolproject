#requires -Version 7.6
# Einmal pro Anzeige-Modul laden. Zeichnungen und Farben bleiben editierbare Daten.
$visualAssetDirectory = Join-Path $PSScriptRoot '../../../Assets'
$script:VisualTheme = Import-JrpgStaticData (Join-Path $visualAssetDirectory 'Themes/Standard.json')
$script:VisualAnimations = Import-JrpgStaticData (Join-Path $visualAssetDirectory 'Animationen/Kampf.json')
$script:VisualAscii = @{}
$script:VisualSprites = @{}
$script:VisualMiniAscii = @{}
$script:VisualMiniSprites = @{}
foreach ($spriteName in @('LokRechts','LokLinks','ErsteKlasse','ZweiteKlasse','Restaurant','Doppelstock','Entgleist')) {
    $script:VisualAscii[$spriteName] = @(Get-Content -LiteralPath (Join-Path $visualAssetDirectory "ASCII/Zuege/$spriteName.txt") -Encoding utf8)
    $script:VisualSprites[$spriteName] = @(Get-Content -LiteralPath (Join-Path $visualAssetDirectory "Sprites/Zuege/$spriteName.txt") -Encoding utf8)
    $script:VisualMiniAscii[$spriteName] = @(Get-Content -LiteralPath (Join-Path $visualAssetDirectory "ASCII/Kompakt/$spriteName.txt") -Encoding utf8)
    $script:VisualMiniSprites[$spriteName] = @(Get-Content -LiteralPath (Join-Path $visualAssetDirectory "Sprites/Kompakt/$spriteName.txt") -Encoding utf8)
    if ($script:VisualSprites[$spriteName].Count -ne 5 -or
        @($script:VisualSprites[$spriteName] | Where-Object { $_ -notmatch '^[.DBWRKHX]{15}$' }).Count -ne 0 -or
        $script:VisualMiniSprites[$spriteName].Count -ne 3 -or
        @($script:VisualMiniSprites[$spriteName] | Where-Object { $_ -notmatch '^[.DBWRKHX]{9}$' }).Count -ne 0 -or
        $script:VisualAscii[$spriteName].Count -ne 5 -or $script:VisualMiniAscii[$spriteName].Count -ne 3) {
        throw "Ungültige Sprite-Datei: $spriteName (Assets)"
    }
}
foreach ($animationName in $script:VisualAnimations.Keys) {
    $animation = $script:VisualAnimations[$animationName]
    if ($animation.Bewegung.Count -ne $animation.Effekt.Count) { throw "Ungleiche Animationslängen: $animationName" }
}

$script:VisualTitle = @(Get-Content -LiteralPath (Join-Path $visualAssetDirectory 'ASCII/Umgebung/Titel.txt') -Encoding utf8)
