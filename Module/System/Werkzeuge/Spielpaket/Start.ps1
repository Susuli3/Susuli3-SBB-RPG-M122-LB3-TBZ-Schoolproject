#requires -Version 7.6
# Dieser Einstieg liegt nur im fertigen Spiel direkt neben SBB-JRPG-Main.ps1.
# Im Build wird der öffentliche Fingerabdruck eingesetzt. Es gibt kein Geheimnis.
[CmdletBinding()]
param(
    [switch]$Pruefen,
    [switch]$Offline,
    [switch]$Windowed,
    [ValidateSet('Automatisch','PowerShell','Avalonia')][string]$Renderer
)
$ErrorActionPreference = 'Stop'
$pin = '__SIGNING_SHA256__'
$root = $PSScriptRoot
try {
    Write-Host 'SBB JRPG   |   Spieldateien werden geprüft …'
    $path = Join-Path $root 'Module/System/Paket.p7m'
    $packet = [System.Security.Cryptography.Pkcs.SignedCms]::new()
    $packet.Decode([IO.File]::ReadAllBytes($path))
    $packet.CheckSignature($true)
    if ($packet.SignerInfos.Count -ne 1 -or
        $packet.SignerInfos[0].Certificate.GetCertHashString('SHA256') -ne $pin) {
        throw 'Das Paket stammt nicht vom erwarteten Herausgeber.'
    }

    # Die signierte Liste schützt neben den Skripten auch DLLs, Bilder und Daten.
    $text = [Text.Encoding]::UTF8.GetString($packet.ContentInfo.Content)
    $expected = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($line in $text.Split([char]10)) {
        if ($line -cnotmatch '^([A-F0-9]{64})  (.+)$') { throw 'Ungültiger Eintrag im Paketverzeichnis.' }
        $hash = $Matches[1]
        $name = $Matches[2]
        if ($name -match '(^/|\\|:|(^|/)\.\.?(?:/|$))' -or -not $expected.Add($name)) {
            throw "Ungültiger Dateiname im Paket – $name"
        }
        $file = Join-Path $root $name
        if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "Datei fehlt – $name" }
        if ((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $hash) {
            throw "Datei wurde verändert – $name"
        }
    }
    foreach ($required in 'SBB-JRPG-Main.ps1','Start.ps1','Spiel starten.exe') {
        if (-not $expected.Contains($required)) { throw "Unvollständiges Paket – $required" }
    }
    # Eigene Spielstände und zusätzliche Fahrpläne dürfen neben dem Paket liegen.
    # Unerwarteter Programmcode kann dagegen die Modul- oder DLL-Suche verändern.
    foreach ($file in Get-ChildItem -LiteralPath $root -File -Force -Recurse) {
        $name = [IO.Path]::GetRelativePath($root, $file.FullName).Replace('\','/')
        if ($expected.Contains($name)) { continue }
        if ($name -match '\.(ps1|psm1|psd1|ps1xml|dll|exe|com|bat|cmd|dylib|so(\.\d+)*|config|deps\.json|runtimeconfig\.json)$') {
            throw "Zusätzliche Programmdatei – $name"
        }
    }
    Write-Host "$($expected.Count) Dateien erfolgreich geprüft." -ForegroundColor Green
} catch {
    Write-Host "Start gestoppt. $($_.Exception.Message)" -ForegroundColor Red
    Write-Host 'Entpacke den offiziellen Download erneut in einen leeren Ordner. Behalte deine Spielstände.'
    exit 1
}
if ($Pruefen) { return }
[void]$PSBoundParameters.Remove('Pruefen')
& (Join-Path $root 'SBB-JRPG-Main.ps1') @PSBoundParameters
