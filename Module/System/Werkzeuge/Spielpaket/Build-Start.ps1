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
# Den Quellpfad vor dem Aufruf von csc vollständig auflösen. Der ältere
# Framework-Compiler erhält nur einfache Dateinamen ohne relative Verzeichnisse.
$sourcePath = Join-Path $PSScriptRoot '../../../Anzeige/Fenster/Spielstart/Spielstart.cs'
$source = (Get-Item -LiteralPath $sourcePath -ErrorAction Stop).FullName
$target = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputFile)
$temp = [IO.Directory]::CreateTempSubdirectory('sbb-start-')
try {
    [IO.File]::Copy($source, (Join-Path $temp.FullName 'Spielstart.cs'))
    Push-Location -LiteralPath $temp.FullName
    try {
        'internal static class Build { public const string Tag="' + $Tag + '", Pin="' + $Pin.ToUpperInvariant() + '"; }' |
            Set-Content -LiteralPath 'Build.cs' -Encoding utf8BOM
        $options = @(
            '/nologo', '/noconfig', '/target:winexe', '/platform:anycpu', '/optimize+'
            '/codepage:65001', '/out:Spielstart.exe'
            '/reference:System.dll', '/reference:System.Security.dll', '/reference:System.Windows.Forms.dll'
            'Spielstart.cs', 'Build.cs'
        )
        & $compiler @options
        if ($LASTEXITCODE -ne 0) { throw "Windows-Starter konnte nicht gebaut werden ($LASTEXITCODE)." }
    } finally { Pop-Location }

    # Den endgültigen Namen mit Leerzeichen erst nach erfolgreichem Build vergeben.
    [IO.File]::Copy((Join-Path $temp.FullName 'Spielstart.exe'), $target)
} finally { $temp.Delete($true) }
