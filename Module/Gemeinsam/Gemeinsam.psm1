#requires -Version 7.6
# Ein gemeinsamer Modul-Scope pro Sitzung. Nur die Leser besitzen den Katalog.
# Spielzustand und Anzeige gehören weiterhin den jeweiligen Fachmodulen.
. (Join-Path $PSScriptRoot 'Sprache.ps1')
. (Join-Path $PSScriptRoot 'JsonDaten.ps1')
. (Join-Path $PSScriptRoot 'XmlDaten.ps1')
. (Join-Path $PSScriptRoot 'MarkdownDaten.ps1')

function Get-JrpgVersion {
    # Die Modulversion liefert auch die sichtbare Spielversion.
    $version = $ExecutionContext.SessionState.Module.Version
    $fields = if ($version.Build -gt 0) { 3 } else { 2 }
    return 'v' + $version.ToString($fields)
}
