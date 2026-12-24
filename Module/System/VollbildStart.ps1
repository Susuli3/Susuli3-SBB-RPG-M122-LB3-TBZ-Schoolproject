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

# Ein eigener Spielprozess ohne Konsole hält das Alpenfenster am Leben.
# Das aufrufende Terminal wird weder versteckt noch geschlossen.
function Start-JrpgWindowSession {
    param([string]$EntryPath, [System.Collections.IDictionary]$EntryParameters)

    # Aufrufe mit Save-, API- oder Diagnoseparametern bleiben synchron.
    foreach ($key in $EntryParameters.Keys) {
        if ($key -notin 'Renderer','Windowed','Offline','NewGame') { return 'Direkt' }
    }
    $process = $null
    try {
        $name = 'SBB-JRPG-' + [guid]::NewGuid().ToString('N')
        $info = [Diagnostics.ProcessStartInfo]::new()
        $info.FileName = Join-Path $PSHOME $(if ($IsWindows) { 'pwsh.exe' } else { 'pwsh' })
        $info.UseShellExecute = $false
        $info.CreateNoWindow = $true
        $info.RedirectStandardOutput = $true
        $info.RedirectStandardInput = $true
        $info.StandardOutputEncoding = $info.StandardInputEncoding = [Text.UTF8Encoding]::new($false)
        $info.WorkingDirectory = Split-Path -Parent $EntryPath
        $info.Environment['SBB_JRPG_WINDOW_HANDOFF'] = $name
        foreach ($value in '-NoLogo','-NoProfile','-NonInteractive','-File',$EntryPath,'-Renderer','Avalonia') {
            $info.ArgumentList.Add($value)
        }
        foreach ($switchName in 'Offline','NewGame','Windowed') {
            if ($EntryParameters[$switchName]) { $info.ArgumentList.Add('-' + $switchName) }
        }

        $process = [Diagnostics.Process]::Start($info)
        # Nur die zum Start gehörende Rückmeldung zählt. Vorher dürfen
        # Meldungen der Paketprüfung auf demselben Ausgabekanal erscheinen.
        $timer = [Diagnostics.Stopwatch]::StartNew()
        while ($timer.ElapsedMilliseconds -lt 40000) {
            $line = $process.StandardOutput.ReadLineAsync()
            $remaining = [Math]::Max(1, 40000 - [int]$timer.ElapsedMilliseconds)
            if (-not $line.Wait($remaining) -or $null -eq $line.Result) { break }
            if ($line.Result -ceq $name) {
                $process.StandardInput.WriteLine($name)
                $process.StandardInput.Flush()
                return 'Fenster'
            }
        }
        return 'Terminal'
    } catch {
        Write-Verbose $_.Exception.Message
        return 'Terminal'
    } finally {
        if ($process) {
            # Bei Zeitüberschreitung erhält der Spielprozess keine Bestätigung.
            # Er beendet sich dann vor der Spielschleife und schliesst sein Fenster.
            $process.StandardInput.Dispose()
            $process.StandardOutput.Dispose()
            $process.Dispose()
        }
    }
}

function Confirm-JrpgWindowSession([string]$Name) {
    [Console]::Out.WriteLine($Name)
    [Console]::Out.Flush()
    if ([Console]::In.ReadLine() -cne $Name) { throw 'Fensterstart abgebrochen.' }
}
