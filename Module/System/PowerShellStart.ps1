#requires -Version 5.1
<#
Startet den urspruenglichen Einstieg in PowerShell 7.6 oder neuer.
Diese Datei und die Einstiege muessen weiterhin in 5.1 parsbar bleiben.
Keine Installation, keine Policy-Aenderung und keine Adminrechte.
#>
[CmdletBinding(DefaultParameterSetName = 'Start')]
param(
    [Parameter(Mandatory = $true, ParameterSetName = 'Start')]
    [string]$EntryPath,
    [Parameter(Mandatory = $true, ParameterSetName = 'Start')]
    [System.Collections.IDictionary]$EntryParameters,
    [Parameter(Mandatory = $true, ParameterSetName = 'Child')]
    [string]$PayloadName
)
$ErrorActionPreference = 'Stop'

function Test-RequiredVersion {
    param($Version)
    return (($Version.Major -gt 7) -or
        ($Version.Major -eq 7 -and $Version.Minor -ge 6))
}

try {
    # Der neue Prozess liest seine Argumente aus einer temporaeren Umgebungsvariable.
    # Damit bleiben Leerzeichen, Umlaute, leere Strings und Schalterwerte erhalten.
    if ($PSCmdlet.ParameterSetName -eq 'Child') {
        if (-not (Test-RequiredVersion $PSVersionTable.PSVersion)) {
            throw 'PowerShell 7.6 oder neuer ist erforderlich.'
        }
        $json = [Environment]::GetEnvironmentVariable($PayloadName, 'Process')
        [Environment]::SetEnvironmentVariable($PayloadName, $null, 'Process')
        if ([string]::IsNullOrEmpty($json)) { throw 'Startparameter fehlen.' }
        $payload = ConvertFrom-Json -InputObject $json -AsHashtable -DateKind String
        $target = [string]$payload.EntryPath
        $parameters = $payload.Parameters
        # Nur die beiden bekannten Einstiege duerfen gestartet werden.
        $projectRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
        $allowed = @(
            (Join-Path $projectRoot 'SBB-JRPG-Main.ps1')
            (Join-Path $projectRoot 'SBB-JRPG-Tests.ps1')
        )
        if ($target -notin $allowed) { throw 'Unbekannter Spieleinstieg.' }
        $global:LASTEXITCODE = 0
        & $target @parameters
        $success = $?
        $entryExitCode = $LASTEXITCODE
        if ($entryExitCode -ne 0) { exit $entryExitCode }
        if (-not $success) { exit 1 }
        exit 0
    }

    # Zuerst die normale Windows-Installation, danach alle PATH-Treffer.
    $candidates = @()
    if ($env:OS -eq 'Windows_NT' -and $env:ProgramFiles) {
        $candidates += Join-Path $env:ProgramFiles 'PowerShell/7/pwsh.exe'
    }
    $candidates += @(Get-Command pwsh -CommandType Application -All -ErrorAction SilentlyContinue |
        ForEach-Object { $_.Source })

    $executable = $null
    foreach ($candidate in ($candidates | Select-Object -Unique)) {
        if (-not (Test-Path -LiteralPath $candidate -PathType Leaf)) { continue }
        try {
            $versionOutput = @(& $candidate --version 2>$null)
            if ($LASTEXITCODE -ne 0) { continue }
            if (($versionOutput -join ' ') -match 'PowerShell\s+(\d+\.\d+(?:\.\d+)?)') {
                $version = [version]$Matches[1]
                if (Test-RequiredVersion $version) {
                    $executable = $candidate
                    break
                }
            }
        }
        catch { continue }
    }
    if (-not $executable) {
        throw 'PowerShell 7.6 LTS oder neuer wurde nicht gefunden. Installation: https://aka.ms/powershell'
    }

    $parameters = @{}
    foreach ($key in $EntryParameters.Keys) {
        $value = $EntryParameters[$key]
        if ($value -is [System.Management.Automation.SwitchParameter]) {
            $value = [bool]$value
        }
        $parameters[$key] = $value
    }
    $json = ConvertTo-Json -InputObject @{
        EntryPath = $EntryPath
        Parameters = $parameters
    } -Depth 5 -Compress
    $name = 'SBB_JRPG_START_' + [guid]::NewGuid().ToString('N')
    try {
        [Environment]::SetEnvironmentVariable($name, $json, 'Process')
        Write-Host 'PowerShell 7 wird gestartet ...'
        & $executable -NoProfile -File $PSCommandPath -PayloadName $name
        $childExitCode = $LASTEXITCODE
    }
    finally {
        [Environment]::SetEnvironmentVariable($name, $null, 'Process')
    }
    exit $childExitCode
}
catch {
    Write-Host ('START-FEHLER: ' + $_.Exception.Message) -ForegroundColor Red
    exit 1
}
