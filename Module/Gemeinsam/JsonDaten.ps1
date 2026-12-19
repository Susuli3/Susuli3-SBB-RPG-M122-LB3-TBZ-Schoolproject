#requires -Version 7.6
<#
Gemeinsamer Datenlader. JSON enthaelt ausschliesslich statische Werte.
Module stellen Spiellogik bereit, diese Datei fuehrt keine Daten als Code aus.
#>
function Import-JrpgStaticData([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw ('Statische Datendatei fehlt: ' + $Path)
    }

    $schemaPath = [System.IO.Path]::ChangeExtension($Path, '.schema.json')
    if (-not (Test-Path -LiteralPath $schemaPath -PathType Leaf)) {
        throw ('JSON-Schema fehlt: ' + $schemaPath)
    }

    $json = Get-Content -LiteralPath $Path -Raw -Encoding utf8 -ErrorAction Stop
    $valid = Test-Json -Json $json -SchemaFile $schemaPath -ErrorAction Stop
    if (-not $valid) {
        throw ('Statische Spieldaten sind ungueltig: ' + $Path)
    }

    # -AsHashtable erhaelt die bisherige Tabellenschnittstelle.
    # Speicherdaten bleiben absichtlich PSCustomObject, nicht Hashtable.
    $data = ConvertFrom-Json -InputObject $json -AsHashtable -Depth 32 -ErrorAction Stop
    if ($null -eq $data -or $data.Count -eq 0) {
        throw ('Statische Tabelle ist leer: ' + $Path)
    }
    return $data
}
