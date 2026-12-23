#requires -Version 7.6
# Einmal pro Anzeige-Modul laden. Zeichnungen und Farben bleiben editierbare Daten.
$visualAssetDirectory = Join-Path $PSScriptRoot '../../../Assets'
$script:VisualTheme = Import-JrpgStaticData (Join-Path $visualAssetDirectory 'Themes/Standard.json')
$script:NormalTheme = $script:VisualTheme
Update-JrpgStyle
# Die Pixeleinstellung ändert nur den Renderer. Für die Zeitachse ist jedes
# XML-Bild ein zusammengehöriges Paar aus Bewegung und Effekt.
function Import-AnimationTimeline([string]$Directory) {
    $document = Read-JrpgXml (Join-Path $Directory 'Kampf.xml') (Join-Path $Directory 'Kampf.xsd')
    $animations = @{}
    foreach ($action in $document.SelectNodes('/Animationen/Aktion')) {
        if ($animations.ContainsKey($action.id)) { throw "Doppelte Animation: $($action.id)" }
        $animations[$action.id] = @{
            DauerMillisekunden = [int]$action.dauer
            Bewegung = @($action.Bild | ForEach-Object { [int]$_.versatz })
            Effekt = @($action.Bild | ForEach-Object { $_.GetAttribute('effekt') })
        }
    }
    foreach ($id in 'Angriff','Heilung','Verteidigung','Entgleisung','Kontrolle','Bahnhof','Faehigkeit','Gegner') {
        if (-not $animations.ContainsKey($id)) { throw "Animation fehlt: $id" }
    }
    return $animations
}
$script:VisualAnimations = Import-AnimationTimeline (Join-Path $visualAssetDirectory 'Animationen')

# Semantische IDs halten die Produktgrafiken auch ausserhalb des Shops lesbar.
$script:productSprites = [ordered]@{
    '[4]' = 'Doppelstockwagen'
    '[5]' = 'Billetkontrolle'
    '[6]' = 'BahnhofJoker'
    '[7]' = 'ZugEvolution'
    '[8]' = 'Traktionsantrieb'
}

# Jede Datei genau einmal lesen. Die klassische Maske bestimmt die Abmessungen
# der zugehörigen Detailmaske. Die kleinen Shopbilder haben ein eigenes Format.
$trainNames = @('LokRechts','LokLinks','ErsteKlasse','ZweiteKlasse','Restaurant','Doppelstock','Entgleist')
$sets = [ordered]@{
    Zuege = $trainNames
    Kompakt = $trainNames
    Mikro = @('LokRechts','LokLinks','Wagen','Doppelstock','Entgleist')
    Umgebung = @('Depot','Shop','Bahnhof','Fahrten','Service','Sieg','Niederlage','Titel','Logo')
    Produkte = $script:productSprites.Values
}
$dimensions = @{ Zuege = @(15,5); Kompakt = @(9,3); Mikro = @(6,3) }
$script:VisualOriginal = @{}
$script:VisualDetail = @{}
foreach ($folder in $sets.Keys) {
    $script:VisualOriginal[$folder] = @{}
    $script:VisualDetail[$folder] = @{}
    foreach ($name in $sets[$folder]) {
        $path = Join-Path $visualAssetDirectory "Sprites/$folder/$name.txt"
        $original = @(Get-Content -LiteralPath $path -Encoding utf8 -ErrorAction Stop)
        if ($dimensions.ContainsKey($folder)) {
            $width, $height = $dimensions[$folder]
            $invalid = @($original | Where-Object { $_.Length -ne $width -or $_ -cnotmatch '^[.DBWRKHX]+$' })
            if ($original.Count -ne $height -or $invalid.Count) { throw "Ungültige Zugmaske: $path" }
        }
        $detailPath = Join-Path $visualAssetDirectory "Sprites/Detail/$folder/$name.txt"
        $script:VisualOriginal[$folder][$name] = $original
        $script:VisualDetail[$folder][$name] = @(Import-DetailMask -Path $detailPath -Original $original -ProductIcon:($folder -eq 'Produkte'))
    }
}
