#requires -Version 7.6
# Die Pipe ist nur für die Anzeige zuständig. Erst nach dem Bereitschaftssignal
# wechselt das Spiel auf das Fenster. Bei Startfehlern bleibt es im Terminal.
function Start-JrpgDisplay {
    param([string]$Renderer, [bool]$Windowed)
    $session = Get-JrpgSession
    $session.Active = 'PowerShell'
    $session.Closing = $false
    $session.Windowed = $Windowed
    $session.Buffer.Clear() | Out-Null
    $session.Requested = $Renderer
    if ($Renderer -eq 'PowerShell') { return }
    if ($Renderer -eq 'Automatisch' -and ([Console]::IsInputRedirected -or [Console]::IsOutputRedirected)) { return }
    $program = Join-Path $script:Root 'Module/Anzeige/Fenster/Laufzeit/Avalonia/Alpenfenster.dll'
    $child = $null
    try {
        if (-not (Test-Path -LiteralPath $program)) { throw 'Grafikpaket fehlt.' }
        if ($IsLinux -and -not $env:DISPLAY) { throw 'Kein X11-Display verfügbar.' }
        $info = [Diagnostics.ProcessStartInfo]::new()
        $info.WorkingDirectory = Split-Path $program
        $info.UseShellExecute = $false
        $info.CreateNoWindow = $true
        $info.RedirectStandardInput = $true
        $info.RedirectStandardOutput = $true
        $info.RedirectStandardError = $true
        $info.StandardInputEncoding = $info.StandardOutputEncoding = [Text.UTF8Encoding]::new($false)
        [void]$info.Environment.Remove('ODP_API_KEY')
        if ($IsMacOS) {
            # Cocoa verlangt den Hauptthread des Prozesses.
            $info.FileName = (Get-Command dotnet -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
            $info.ArgumentList.Add($program)
        } else {
            $info.FileName = [Environment]::ProcessPath
            if ([IO.Path]::GetFileNameWithoutExtension($info.FileName) -ne 'pwsh') {
                $info.FileName = Join-Path $PSHOME $(if ($IsWindows) { 'pwsh.exe' } else { 'pwsh' })
            }
            foreach ($argValue in @('-NoLogo','-NoProfile','-NonInteractive')) { $info.ArgumentList.Add($argValue) }
            if ($IsWindows) { $info.ArgumentList.Add('-STA') }
            $info.ArgumentList.Add('-File')
            $info.ArgumentList.Add((Join-Path $script:Root 'Module/Anzeige/Fenster/Quellcode/Start-Fenster.ps1'))
        }
        $child = [Diagnostics.Process]::Start($info)
        $session.Errors = $child.StandardError.ReadToEndAsync()
        $ready = $child.StandardOutput.ReadLineAsync()
        if (-not $ready.Wait(12000) -or $ready.Result -ne 'BEREIT') { throw 'Das Grafikfenster konnte nicht starten.' }
        $session.Child = $child
        $session.Active = 'Avalonia'
    } catch {
        if ($child) {
            if (-not $child.HasExited) { $child.Kill() }
            $child.Dispose()
        }
        $session.Notice = 'Terminal aktiv · ' + $_.Exception.Message
        Write-JrpgDiagnostic 'Grafikstart fehlgeschlagen'
    }
}

function Stop-JrpgDisplay {
    $session = Get-JrpgSession
    if ($session.Child) {
        $child = $session.Child
        try {
            $child.StandardInput.Close()
            if (-not $child.WaitForExit(2500)) { $child.Kill() }
        } catch { Write-Verbose $_.Exception.Message }
        finally { $child.Dispose() }
        $session.Child = $null
    }
    $session.Active = 'PowerShell'
    $session.ProfileEnabled = $false
    Reset-JrpgPreferences
}
