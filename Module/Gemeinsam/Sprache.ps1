#requires -Version 7.6
# Die Dateien werden pro Modul-Scope einmal zu einem Textkatalog zusammengeführt.
$languageDirectory = Join-Path $PSScriptRoot '../../Sprache/de-CH'
$script:JrpgLanguage = [ordered]@{}
$languageFileNames = @(
    'Allgemein.json', 'Hauptmenue.json', 'Depot.json', 'Kampf.json',
    'Zug.json', 'Fahrten.json', 'Wirtschaft.json'
)
foreach ($languageFileName in $languageFileNames) {
    $languageFilePath = Join-Path $languageDirectory $languageFileName
    $languageGroups = Get-Content -LiteralPath $languageFilePath -Raw -Encoding utf8 -ErrorAction Stop |
        ConvertFrom-Json -AsHashtable -DateKind String -ErrorAction Stop
    foreach ($groupName in $languageGroups.Keys) {
        if ($script:JrpgLanguage.Contains($groupName)) { throw "Doppelte Sprachkategorie: $groupName" }
        $script:JrpgLanguage[$groupName] = $languageGroups[$groupName]
    }
}

$script:JrpgHandbookLegacyTexts = $null
$script:JrpgHandbookLanguagePath = Join-Path $PSScriptRoot '../../Handbuch/Navigation.json'

function Get-GameText([string]$Key) {
    # Alte Schlüssel bleiben kompatibel, obwohl die Texte neu organisiert sind.
    if ($Key.StartsWith('Handbuch.')) {
        $handbookKey = $Key.Substring('Handbuch.'.Length)
        if ($null -eq $script:JrpgHandbookLegacyTexts) {
            $script:JrpgHandbookLegacyTexts = Get-Content -LiteralPath $script:JrpgHandbookLanguagePath -Raw -Encoding utf8 -ErrorAction Stop |
                ConvertFrom-Json -AsHashtable -DateKind String -ErrorAction Stop
        }
        if ($script:JrpgHandbookLegacyTexts.Contains($handbookKey)) {
            return [string]$script:JrpgHandbookLegacyTexts[$handbookKey]
        }
        throw ('Fehlender Sprachschlüssel: ' + $Key)
    }
    $keySegments = $Key.Split('.', 2)
    if ($keySegments.Count -ne 2 -or -not $script:JrpgLanguage.Contains($keySegments[0]) -or
        -not $script:JrpgLanguage[$keySegments[0]].Contains($keySegments[1])) {
        throw ('Fehlender Sprachschlüssel: ' + $Key)
    }
    $displayText = $script:JrpgLanguage[$keySegments[0]][$keySegments[1]]
    if ($displayText -isnot [string] -or [string]::IsNullOrWhiteSpace($displayText)) {
        throw ('Ungültiger Sprachtext: ' + $Key)
    }
    return $displayText
}
