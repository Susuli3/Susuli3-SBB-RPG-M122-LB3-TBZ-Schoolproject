#requires -Version 7.6
# Nur bei Änderungen an AXAML oder C# nötig. Benötigt das .NET-10-SDK.
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
$root = Split-Path $PSScriptRoot
$out = Join-Path $root 'Laufzeit/Avalonia'
dotnet publish (Join-Path $root 'Grafik/Alpenfenster.csproj') -c Release -o $out
dotnet build (Join-Path $PSScriptRoot 'FensterStart/FensterStart.csproj') -c Release -o $out
