#requires -Version 5.1
<#
SBB JRPG - Core-Loader (nur Laden, keine eigenen Spielregeln)

Warum diese Datei?
- Main.ps1 und Tests.ps1 importieren weiterhin genau EINE gemeinsame Datei.
- Die eigentlichen Funktionen liegen geordnet in Core/*.ps1.
- Der Loader startet weder ein Spiel noch einen Test.
- Dadurch können CLI, Tests und eine spätere GUI dieselben Regeln nutzen.
#>

# Die Reihenfolge folgt dem logischen Aufbau des Projekts.
# Alle Dateien werden per Dot-Sourcing in denselben Funktionsbereich geladen.
$moduleOrdner = Join-Path $PSScriptRoot 'Core'
$moduleDateien = @(
    '01-KonsolenUI.ps1'
    '02-ZugUndPassagiere.ps1'
    '03-StreckenUndAPI.ps1'
    '03a-OfflineStrecken.ps1'
    '04-Spielstand.ps1'
    '05-Kampfregeln.ps1'
    '06-Kampfablauf.ps1'
    '07-Depot.ps1'
)

foreach ($datei in $moduleDateien) {
    $pfad = Join-Path $moduleOrdner $datei
    if (-not (Test-Path -LiteralPath $pfad -PathType Leaf)) {
        throw ('Fehlendes Core-Modul: ' + $pfad)
    }
    . $pfad
}
