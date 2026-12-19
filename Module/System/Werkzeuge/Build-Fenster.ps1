#requires -Version 7.6
# Nur bei Änderungen an AXAML oder C# nötig. Benötigt das .NET-10-SDK.
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
$root = (Resolve-Path (Join-Path $PSScriptRoot '../../..')).Path
$out = Join-Path $root 'Module/Anzeige/Fenster/Laufzeit/Avalonia'
# Keine dauerhaften Build-Prozesse starten. Sie können unter Windows das
# Quellverzeichnis noch nach dem erfolgreichen Build gesperrt halten.
$buildOptions = @('-c', 'Release', '-o', $out, '--disable-build-servers')
dotnet publish (Join-Path $root 'Module/Anzeige/Fenster/Quellcode/Alpenfenster.csproj') @buildOptions
dotnet build (Join-Path $root 'Module/Anzeige/Fenster/FensterStart/FensterStart.csproj') @buildOptions
