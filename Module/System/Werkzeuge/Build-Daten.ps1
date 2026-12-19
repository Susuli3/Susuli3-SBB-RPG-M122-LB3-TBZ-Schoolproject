#requires -Version 7.6
# Bereitet Projektdaten ohne Spielstart, Netzabfrage oder Spielstand vor.
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../../..')).Path
foreach ($source in Get-ChildItem -Path "$root/*" -Recurse -File -Include '*.ps1','*.psd1','*.psm1') {
    $errors = $null
    [void][Management.Automation.Language.Parser]::ParseFile($source.FullName,[ref]$null,[ref]$errors)
    if ($errors.Count) { throw ($source.FullName + [Environment]::NewLine + ($errors -join [Environment]::NewLine)) }
}
. (Join-Path $root 'Module/System/Initialisierung.ps1')
Import-Module (Join-Path $root 'Module/Einstellungen/Einstellungen.psd1')
$catalog = (Get-JrpgSession).Catalog
$settings = Get-Content (Join-Path $root 'Module/Einstellungen/Konfiguration/Standard.json') -Raw
if (-not (Test-Json -Json $settings -SchemaFile (Join-Path $root 'Module/Einstellungen/Konfiguration/Einstellungen.schema.json'))) {
    throw 'Standardwerte passen nicht zum Profil.'
}
$network = Get-WorldMapNetwork -Atlas
$lines = @(
    '# Einstellungen'
    ''
    "Die Weltkarte mit Kantonszoom enthält $($network.Stations.Count) Bahnhöfe. Die Optionen gelten für alle Spielstände."
    foreach ($group in $catalog.Keys) {
        ''
        "## $group"
        ''
        '| Einstellung | Auswahl | Funktion |'
        '|---|---|---|'
        foreach ($item in $catalog[$group]) {
            "| $($item.Titel) | $($item.Werte -join ' / ') | $($item.Hinweis) |"
        }
    }
)
Set-Content (Join-Path $root 'Dokumentation/Einstellungen.md') -Value $lines -Encoding utf8
& (Join-Path $PSScriptRoot 'Export-Streckenregister.ps1')
