#requires -Version 7.6
# Einmal pro Anzeige-Modul laden. Zeichnungen und Farben bleiben editierbare Daten.
$visualAssetDirectory = Join-Path $PSScriptRoot '../../../Assets'
$script:VisualTheme = Import-JrpgStaticData (Join-Path $visualAssetDirectory 'Themes/Standard.json')
$script:NormalTheme = $script:VisualTheme
Update-JrpgStyle
function Import-AnimationTimeline {
    $visualAssetDirectory = Join-Path $PSScriptRoot '../../../Assets'
    # Klassische Darstellung behält die bisherigen JSON-Sequenzen.
    if (($env:SBB_JRPG_CLASSIC_PIXELS -eq '1' -or $script:Prefs.Pixels -eq 'Klassisch')) {
        $script:VisualAnimations = Import-JrpgStaticData (Join-Path $visualAssetDirectory 'Animationen/Kampf.json')
    } else {
        $script:VisualAnimations = @{}
        $timelines = Read-JrpgXml (Join-Path $visualAssetDirectory 'Animationen/Kampf.xml') (Join-Path $visualAssetDirectory 'Animationen/Kampf.xsd')
        foreach ($action in $timelines.SelectNodes('/Animationen/Aktion')) {
            $script:VisualAnimations[$action.id] = @{
                DauerMillisekunden = [int]$action.dauer
                Bewegung = @($action.Bild | ForEach-Object { [int]$_.versatz })
                Effekt = @($action.Bild | ForEach-Object { $_.GetAttribute('effekt') })
            }
        }
    }
}
Import-AnimationTimeline
$script:VisualSprites = @{}
$script:VisualMicroSprites = @{}
$script:VisualMiniSprites = @{}
foreach ($spriteName in @('LokRechts','LokLinks','ErsteKlasse','ZweiteKlasse','Restaurant','Doppelstock','Entgleist')) {
    $script:VisualSprites[$spriteName] = @(Get-Content -LiteralPath (Join-Path $visualAssetDirectory "Sprites/Zuege/$spriteName.txt") -Encoding utf8)
    $script:VisualMicroSprites[$spriteName] = @(Get-Content -LiteralPath (Join-Path $visualAssetDirectory "Sprites/Mikro/$spriteName.txt") -Encoding utf8)
    $script:VisualMiniSprites[$spriteName] = @(Get-Content -LiteralPath (Join-Path $visualAssetDirectory "Sprites/Kompakt/$spriteName.txt") -Encoding utf8)
    if ($script:VisualSprites[$spriteName].Count -ne 5 -or
        @($script:VisualSprites[$spriteName] | Where-Object { $_ -notmatch '^[.DBWRKHX]{15}$' }).Count -ne 0 -or
        $script:VisualMiniSprites[$spriteName].Count -ne 3 -or
        @($script:VisualMiniSprites[$spriteName] | Where-Object { $_ -notmatch '^[.DBWRKHX]{9}$' }).Count -ne 0 -or
        $script:VisualMicroSprites[$spriteName].Count -ne 3 -or
        @($script:VisualMicroSprites[$spriteName] | Where-Object { $_ -notmatch '^[.DBWRKHX]{6}$' }).Count -ne 0) {
        throw "Ungültige Sprite-Datei: $spriteName (Assets)"
    }
}
foreach ($animationName in $script:VisualAnimations.Keys) {
    $animation = $script:VisualAnimations[$animationName]
    if ($animation.Bewegung.Count -ne $animation.Effekt.Count) { throw "Ungleiche Animationslängen: $animationName" }
}

$script:VisualTitle = @(Get-Content -LiteralPath (Join-Path $visualAssetDirectory 'Sprites/Umgebung/Titel.txt') -Encoding utf8)

$script:VisualScenes = @{}
foreach ($sceneName in @('Depot','Shop','Bahnhof','Fahrten','Service','Sieg','Niederlage')) {
    $script:VisualScenes[$sceneName] = @(Get-Content -LiteralPath (Join-Path $visualAssetDirectory "Sprites/Umgebung/$sceneName.txt") -Encoding utf8)
}

$script:VisualLogo = @(Get-Content -LiteralPath (Join-Path $visualAssetDirectory 'Sprites/Umgebung/Logo.txt') -Encoding utf8)

$script:VisualProductIcons = @{}
# Semantische IDs halten die Produktgrafiken auch ausserhalb des Shops lesbar.
$script:productSprites = [ordered]@{
    '[4]' = 'Doppelstockwagen'
    '[5]' = 'Billetkontrolle'
    '[6]' = 'BahnhofJoker'
    '[7]' = 'ZugEvolution'
    '[8]' = 'Traktionsantrieb'
}
foreach ($icon in $productSprites.GetEnumerator()) {
    $script:VisualProductIcons[$icon.Key] = @(Get-Content -LiteralPath (Join-Path $visualAssetDirectory ("Sprites/Produkte/" + $icon.Value + '.txt')) -Encoding utf8)
}

# Originalmasken bleiben für klassische Darstellung und Archiv erhalten.
$script:VisualDetail = @{}
foreach ($folder in @('Zuege','Kompakt','Mikro','Umgebung','Produkte')) {
    $script:VisualDetail[$folder] = @{}
    $originalFolder = Join-Path $visualAssetDirectory "Sprites/$folder"
    foreach ($file in Get-ChildItem -LiteralPath $originalFolder -Filter '*.txt' -File) {
        $original = @(Get-Content -LiteralPath $file.FullName -Encoding utf8)
        $detailPath = Join-Path $visualAssetDirectory "Sprites/Detail/$folder/$($file.Name)"
        $script:VisualDetail[$folder][$file.BaseName] = @(Import-DetailMask -Path $detailPath -Original $original -ProductIcon:($folder -eq 'Produkte'))
    }
}
