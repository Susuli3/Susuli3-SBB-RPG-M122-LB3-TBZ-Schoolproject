#requires -Version 7.6
# Der separate Prozess nutzt die .NET-Laufzeit von pwsh. So blockiert
# die grafische Ereignisschleife weder den Spielablauf noch die Konsole.
$ErrorActionPreference = 'Stop'
$directory = Join-Path $PSScriptRoot '../Laufzeit/Avalonia'
$rid = [Runtime.InteropServices.RuntimeInformation]::RuntimeIdentifier
$native = Join-Path $directory "runtimes/$rid/native"
# Die nativen Bibliotheken neben den verwalteten DLLs suchen lassen.
# Ein eigener Ladekontext löst Plattformen anhand von .deps.json auf.
$bootstrap = [Reflection.Assembly]::LoadFrom((Join-Path $directory 'FensterStart.dll'))
[AlpenStart]::Run((Join-Path $directory 'Alpenfenster.dll'), $native)
