#requires -Version 7.6
# Den lokalen Framework-Compiler verwenden. Das Zielsystem benötigt kein SDK.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^v[0-9]+(\.[0-9]+){1,3}(?:-pakete)?$')][string]$Tag,
    [Parameter(Mandatory)][ValidatePattern('^[0-9a-fA-F]{64}$')][string]$Pin,
    [Parameter(Mandatory)][string]$OutputFile
)
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
$compiler = Join-Path $env:WINDIR 'Microsoft.NET/Framework64/v4.0.30319/csc.exe'
$temp = [IO.Directory]::CreateTempSubdirectory('sbb-start-')
try {
    $constants = Join-Path $temp.FullName 'Build.cs'
    'internal static class Build { public const string Tag="' + $Tag + '", Pin="' + $Pin.ToUpperInvariant() + '"; }' |
        Set-Content -LiteralPath $constants -Encoding utf8BOM
    & $compiler /nologo /noconfig /target:winexe /platform:anycpu /optimize+ /codepage:65001 "/out:$OutputFile" /reference:System.dll /reference:System.Security.dll /reference:System.Windows.Forms.dll "$PSScriptRoot/../../../Anzeige/Fenster/Spielstart/Spielstart.cs" $constants
} finally { $temp.Delete($true) }
