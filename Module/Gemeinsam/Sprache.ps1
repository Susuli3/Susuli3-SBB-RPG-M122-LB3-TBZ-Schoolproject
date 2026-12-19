#requires -Version 7.6
# Zentrale, nicht ausführbare Textressource. Jeder Modul-Scope lädt sie einmal.
$languagePath = Join-Path $PSScriptRoot '../Anzeige/Sprache/de-CH.json'
$script:JrpgLanguage = Get-Content -LiteralPath $languagePath -Raw -Encoding utf8 -ErrorAction Stop |
    ConvertFrom-Json -AsHashtable -DateKind String -ErrorAction Stop

function Get-GameText([string]$Key) {
    $parts = $Key.Split('.', 2)
    if ($parts.Count -ne 2 -or -not $script:JrpgLanguage.Contains($parts[0]) -or
        -not $script:JrpgLanguage[$parts[0]].Contains($parts[1])) {
        throw ('Fehlender Sprachschlüssel: ' + $Key)
    }
    $value = $script:JrpgLanguage[$parts[0]][$parts[1]]
    if ($value -isnot [string] -or [string]::IsNullOrWhiteSpace($value)) {
        throw ('Ungültiger Sprachtext: ' + $Key)
    }
    return $value
}
