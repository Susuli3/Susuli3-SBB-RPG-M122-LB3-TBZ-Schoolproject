#requires -Version 7.6
# Nur bei Änderungen an AXAML oder C# nötig. Benötigt das .NET-10-SDK.
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
$root = (Resolve-Path (Join-Path $PSScriptRoot '../../..')).Path
$out = Join-Path $root 'Module/Anzeige/Fenster/Laufzeit/Avalonia'
dotnet publish (Join-Path $root 'Module/Anzeige/Fenster/Quellcode/Alpenfenster.csproj') -c Release -o $out
dotnet build (Join-Path $root 'Module/Anzeige/Fenster/FensterStart/FensterStart.csproj') -c Release -o $out
