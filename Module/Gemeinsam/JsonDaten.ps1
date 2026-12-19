#requires -Version 7.6
<#
Gemeinsamer Datenlader. JSON enthaelt ausschliesslich statische Werte.
Module stellen Spiellogik bereit, diese Datei fuehrt keine Daten als Code aus.
#>
# Ehemalige PSD1-Tabellen waren nicht zwischen Gross-/Kleinschreibung unterscheidend.
# Nur diese migrierten Tabellen erhalten dieselbe Hashtable-Semantik.
function ConvertTo-JrpgLegacyData($Value) {
    if ($Value -is [System.Collections.IDictionary]) {
        $convertedTable = @{}
        foreach ($entryKey in $Value.Keys) {
            $convertedTable[$entryKey] = ConvertTo-JrpgLegacyData $Value[$entryKey]
        }
        return $convertedTable
    }
    if ($Value -is [array]) {
        $convertedArray = @(foreach ($arrayEntry in $Value) {
            # Ein verschachteltes Array darf nicht durch die Pipeline abgeflacht werden.
            ,(ConvertTo-JrpgLegacyData $arrayEntry)
        })
        return ,$convertedArray
    }
    return $Value
}

function Import-JrpgStaticData([string]$Path, [switch]$LegacyHashtable) {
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
    $data = ConvertFrom-Json -InputObject $json -AsHashtable -DateKind String -Depth 32 -ErrorAction Stop
    if ($null -eq $data -or $data.Count -eq 0) {
        throw ('Statische Tabelle ist leer: ' + $Path)
    }
    # Textschlüssel werden erst nach der Schema-Prüfung aufgelöst.
    # Die Tabellen liefern weiterhin dieselben Feldnamen und Datentypen.
    foreach ($record in @($data.Values)) {
        if ($record -isnot [System.Collections.IDictionary]) { continue }
        foreach ($field in @($record.Keys)) {
            $value = $record[$field]
            if ($value -is [string] -and $value.StartsWith('@Text:')) {
                $record[$field] = Get-GameText $value.Substring(6)
            }
        }
    }
    if ($LegacyHashtable) { return (ConvertTo-JrpgLegacyData $data) }
    return $data
}
