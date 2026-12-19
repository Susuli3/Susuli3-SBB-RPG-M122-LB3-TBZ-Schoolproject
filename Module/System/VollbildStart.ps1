#requires -Version 7.6
# Ein eigenes Windows-Terminal-Fenster; keine globalen Terminal-Einstellungen.
function Start-GameFullscreen {
    param([string]$EntryPath, [System.Collections.IDictionary]$EntryParameters)
    if (-not $IsWindows -or $Host.Name -ne 'ConsoleHost' -or ('Windowed' -in @($EntryParameters.Keys))) { return $false }
    # Direkte Save-/API-/Test-Aufrufe bleiben im bestehenden Host.
    foreach ($parameterName in $EntryParameters.Keys) {
        if ($parameterName -notin @('Offline','NewGame','Renderer')) { return $false }
    }
    try {
        if ([Console]::IsInputRedirected -or [Console]::IsOutputRedirected) { return $false }
        if ($EntryPath.Contains(';')) { return $false }
        $terminalCommand = Get-Command wt.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $terminalCommand) { return $false }
        $startInfo = [System.Diagnostics.ProcessStartInfo]::new()
        $startInfo.FileName = $terminalCommand.Source
        $startInfo.UseShellExecute = $false
        $terminalArguments = @('-w','new','--fullscreen','new-tab','--startingDirectory',(Split-Path -Parent $EntryPath), (Join-Path $PSHOME 'pwsh.exe'),'-NoLogo','-NoProfile','-File',$EntryPath,'-Windowed')
        foreach ($terminalArgument in $terminalArguments) { $startInfo.ArgumentList.Add($terminalArgument) }
        foreach ($parameterName in $EntryParameters.Keys) {
            if ($parameterName -eq 'Renderer') {
                $startInfo.ArgumentList.Add('-Renderer')
                $startInfo.ArgumentList.Add('PowerShell')
                continue
            }
            if ($EntryParameters[$parameterName]) { $startInfo.ArgumentList.Add('-' + $parameterName) }
        }
        $terminalProcess = [System.Diagnostics.Process]::Start($startInfo)
        if ($null -eq $terminalProcess) { return $false }
        # wt ist ein Launcher. Ein schneller Fehler darf das Spiel nicht beenden.
        if ($terminalProcess.WaitForExit(1500) -and $terminalProcess.ExitCode -ne 0) { return $false }
        return $true
    }
    catch { return $false }
}
