#requires -Version 7.6
# Optionaler Pester-Adapter; keine Abhängigkeit für die normale Selbsttest-Suite.
Describe 'SBB JRPG native Selbsttests' {
    It 'führt die vollständige Spielsuite in einem isolierten Prozess aus' {
        $projectRoot = Split-Path -Parent $PSScriptRoot
        $testDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ('SBB-JRPG-Pester-' + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $testDirectory -Force | Out-Null
        try {
            $powerShellExecutable = (Get-Process -Id $PID).Path
            $testOutput = & $powerShellExecutable -NoProfile -File (Join-Path $projectRoot 'SBB-JRPG-Tests.ps1') -SelfTest -SavePath (Join-Path $testDirectory 'test.json') 2>&1
            $nativeExitCode = $LASTEXITCODE
            $nativeExitCode | Should -Be 0 -Because ($testOutput -join "`n")
        }
        finally {
            Remove-Item -LiteralPath $testDirectory -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}
