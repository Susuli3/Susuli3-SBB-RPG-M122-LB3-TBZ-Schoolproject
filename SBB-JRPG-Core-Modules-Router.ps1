#requires -Version 5.1
<#
MODUL-ROUTER: NICHT SELBST EIN MODUL

Main und Tests laden diesen kleinen Router per Dot-Sourcing. Der Router
importiert richtige .psm1-Module in den jeweiligen Skriptbereich.
Jedes Modul importiert seine Abhängigkeiten auch selbst: Sie können
es für spätere GUIs unabhängig wiederverwenden.
#>

$moduleRoot = Join-Path $PSScriptRoot 'Module'
$moduleFiles = @(
    'Zug\Zug.psm1'
    'Anzeige\Anzeige.psm1'
    'Speicher\Speicher.psm1'
    'Strecke\Strecke.psm1'
    'Kampf\Regeln\Regeln.psm1'
    'Kampf\Ablauf\Ablauf.psm1'
    'Depot\Depot.psm1'
)
foreach ($relativePath in $moduleFiles) {
    $modulePath = Join-Path $moduleRoot $relativePath
    if (-not (Test-Path -LiteralPath $modulePath -PathType Leaf)) {
        throw ('Fehlendes PowerShell-Modul: ' + $modulePath)
    }
    Import-Module $modulePath -ErrorAction Stop -DisableNameChecking
}
