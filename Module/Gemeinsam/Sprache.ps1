#requires -Version 7.6
# Zentrale, nicht ausführbare Textressource. Jeder Modul-Scope lädt sie einmal.
$languagePath = Join-Path $PSScriptRoot '../Anzeige/Sprache/de-CH.json'
$script:JrpgLanguage = Get-Content -LiteralPath $languagePath -Raw -Encoding utf8 -ErrorAction Stop |
    ConvertFrom-Json -AsHashtable -DateKind String -ErrorAction Stop

$script:JrpgHandbookLegacyTexts = $null

function Get-GameText([string]$Key) {
    # Alte Handbuch-Textschlüssel bleiben als kompatibler Lesezugriff verfügbar.
    # Die Ressource liegt getrennt und wird nur bei einem solchen Aufruf geladen.
    if ($Key.StartsWith('Handbuch.')) {
        $handbookKey = $Key.Substring('Handbuch.'.Length)
        if ($null -eq $script:JrpgHandbookLegacyTexts) {
            $handbookLanguagePath = Join-Path $PSScriptRoot '../Anzeige/Handbuch/de-CH.json'
            $script:JrpgHandbookLegacyTexts = (Get-Content -LiteralPath $handbookLanguagePath -Raw -Encoding utf8 |
                ConvertFrom-Json -AsHashtable -DateKind String).Navigation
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
