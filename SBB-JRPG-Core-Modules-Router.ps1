#requires -Version 5.1
<#
MODUL-ROUTER: NICHT SELBST EIN MODUL

Main und Tests laden diesen kleinen Router per Dot-Sourcing. Der Router
importiert richtige .psd1-Manifeste (RootModule: .psm1) in den jeweiligen Skriptbereich.
Jedes Modul importiert seine Abhängigkeiten auch selbst: Sie können
es für spätere GUIs unabhängig wiederverwenden.
#>

$moduleRoot = Join-Path $PSScriptRoot 'Module'
$moduleFiles = @(
    'Zug\Zug-Manifest.psd1'
    'Anzeige\Anzeige-Manifest.psd1'
    'Speicher\Speicher-Manifest.psd1'
    'Strecke\Strecke-Manifest.psd1'
    'Kampf\Regeln\Regeln-Manifest.psd1'
    'Kampf\Ablauf\Ablauf-Manifest.psd1'
    'Depot\Depot-Manifest.psd1'
)
foreach ($relativePath in $moduleFiles) {
    $modulePath = Join-Path $moduleRoot $relativePath
    if (-not (Test-Path -LiteralPath $modulePath -PathType Leaf)) {
        throw ('Fehlendes PowerShell-Modulmanifest: ' + $modulePath)
    }
    Import-Module $modulePath -ErrorAction Stop -DisableNameChecking
}
