#requires -Version 7.6
<#
MODUL-ROUTER: NICHT SELBST EIN MODUL

Main und Tests laden diesen kleinen Router per Dot-Sourcing. Der Router
importiert richtige .psd1-Manifeste (RootModule: .psm1) in den jeweiligen Skriptbereich.
Jedes Modul importiert seine Abhängigkeiten auch selbst: Sie können
es für spätere GUIs unabhängig wiederverwenden.
#>

$moduleRoot = Join-Path $PSScriptRoot 'Module'
$moduleFiles = @(
    'Zug\Zug.psd1'
    'Anzeige\Anzeige.psd1'
    'Wirtschaft\Wirtschaft.psd1'
    'Speicher\Speicher.psd1'
    'Strecke\Strecke.psd1'
    'Kampf\Regeln\Regeln.psd1'
    'Kampf\Ablauf\Ablauf.psd1'
    'Depot\Depot.psd1'
)
foreach ($relativePath in $moduleFiles) {
    $modulePath = Join-Path $moduleRoot $relativePath
    if (-not (Test-Path -LiteralPath $modulePath -PathType Leaf)) {
        throw ('Fehlendes PowerShell-Modulmanifest: ' + $modulePath)
    }
    Import-Module $modulePath -ErrorAction Stop -DisableNameChecking -Force
}
