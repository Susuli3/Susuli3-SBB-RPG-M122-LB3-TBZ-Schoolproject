#requires -Version 7.6
<#
    Integrationstest mit flüchtigem Schlüssel. Installiert keine Zertifikate.
    Nie das zum Test erzeugte Paket verteilen.
#>
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Archive)
$ErrorActionPreference = 'Stop'
$tools = Join-Path $PSScriptRoot '../Module/System/Werkzeuge/Spielpaket'
. "$tools/Paket.ps1"

function Assert-PackageCheck([string]$Root, [bool]$Expected, [string]$Case) {
    # Fehler gehören hier zu den Testfällen. Der ganze Prozess muss korrekt enden.
    $PSNativeCommandUseErrorActionPreference = $false
    $output = & (Join-Path $PSHOME 'pwsh') -NoLogo -NoProfile -File (Join-Path $Root 'SBB-JRPG-Main.ps1') -Pruefen 2>&1
    if (($LASTEXITCODE -eq 0) -ne $Expected -or [bool]($output -match 'Dateien erfolgreich geprüft') -ne $Expected) {
        throw "Unerwartetes Prüfergebnis ($Case) – $output"
    }
    Write-Host "[OK] $Case"
}

$temp = [IO.Directory]::CreateTempSubdirectory('sbb test ')
$key = [Security.Cryptography.RSA]::Create(2048)
$cert = $null
try {
    $request = [Security.Cryptography.X509Certificates.CertificateRequest]::new(
        'CN=SBB-Pakettest', $key, [Security.Cryptography.HashAlgorithmName]::SHA256,
        [Security.Cryptography.RSASignaturePadding]::Pkcs1)
    $cert = $request.CreateSelfSigned([DateTimeOffset]::UtcNow.AddMinutes(-5), [DateTimeOffset]::UtcNow.AddHours(1))
    $pin = $cert.GetCertHashString('SHA256')
    $game = Expand-PlayerArchive $Archive (Join-Path $temp.FullName 'eingang')
    # Die Fensterübergabe läuft auch auf einem Runner ohne Desktop.
    . (Join-Path $game 'Module/System/VollbildStart.ps1')
    $probe = Join-Path $temp.FullName 'Testfenster.ps1'
    @'
param([string]$Renderer, [switch]$Offline, [switch]$NewGame, [switch]$Windowed)
$ErrorActionPreference = 'Stop'
if ($Renderer -ne 'Avalonia' -or -not ($Offline -and $NewGame -and $Windowed)) { exit 1 }
. (Join-Path $PSScriptRoot 'eingang/SBB-JRPG/Module/System/VollbildStart.ps1')
Write-Host 'Paketprüfung'
Confirm-JrpgWindowSession $env:SBB_JRPG_WINDOW_HANDOFF
'@ | Set-Content -LiteralPath $probe -Encoding utf8BOM
    $flags = @{ Offline = $true; NewGame = $true; Windowed = $true }
    if ((Start-JrpgWindowSession $probe $flags) -ne 'Fenster') { throw 'Fensterübergabe fehlgeschlagen.' }
    if ((Start-JrpgWindowSession $probe @{}) -ne 'Terminal') { throw 'Terminalrückfall fehlt.' }
    if ((Start-JrpgWindowSession $probe @{SavePath='Test'}) -ne 'Direkt') { throw 'Direktstart fehlt.' }
    Write-Host '[OK] Fensterübergabe, Terminalrückfall und Direktstart'
    foreach ($name in 'Tests','SBB-JRPG-Tests.ps1','Start.ps1','Spiel starten.exe','Module/System/Werkzeuge','.github','.gitignore','Dokumentation/Archiv') {
        if (Test-Path -LiteralPath (Join-Path $game $name)) { throw "Überzählige Datei – $name" }
    }
    if (Get-ChildItem -LiteralPath $game -Recurse -File -Filter '*.exe') { throw 'EXE im Spielpaket.' }
    Set-PlayerSigner -Game $game -Pin $pin
    Write-SignedIndex $game $cert
    New-PlayerArchives $game $temp.FullName 'v0.0'
    foreach ($ext in 'zip','tar.gz') {
        $copy = Expand-PlayerArchive (Join-Path $temp.FullName "SBB-JRPG-v0.0.$ext") (Join-Path $temp.FullName $ext)
        Assert-PackageCheck $copy $true "$ext vollständig, Pfad mit Leerzeichen"
    }
    $saves = New-Item -ItemType Directory -Path (Join-Path $copy 'saves')
    Set-Content -LiteralPath "$saves/Spiel.json" -Value '{}'
    Assert-PackageCheck $copy $true 'Eigener Spielstand erlaubt'
    $extra = Join-Path $copy 'Module/Fremd.dll'
    Set-Content -LiteralPath $extra -Value 'Test'
    Assert-PackageCheck $copy $false 'Zusätzliche DLL abgelehnt'
    Remove-Item -LiteralPath $extra
    $target = Join-Path $copy 'Assets/Animationen/Kampf.xml'
    Add-Content -LiteralPath $target -Value 'Test'
    Assert-PackageCheck $copy $false 'Geänderte Daten abgelehnt'
    Remove-Item -LiteralPath $target
    Assert-PackageCheck $copy $false 'Fehlende Datei abgelehnt'
    # Auch ein gelöschtes Verzeichnis darf das Spiel nicht in den Entwicklungsmodus versetzen.
    $packet = Join-Path $game 'Module/System/Paket.p7m'
    $bytes = [IO.File]::ReadAllBytes($packet)
    Remove-Item -LiteralPath $packet
    Assert-PackageCheck $game $false 'Fehlende Paketliste abgelehnt'
    $bytes[-1] = $bytes[-1] -bxor 1
    [IO.File]::WriteAllBytes($packet,$bytes)
    Assert-PackageCheck $game $false 'Ungültige Signatur abgelehnt'
    # Eine gültige Signatur eines anderen Schlüssels darf das Paket nicht bestätigen.
    $otherKey = [Security.Cryptography.RSA]::Create(2048)
    try {
        $otherRequest = [Security.Cryptography.X509Certificates.CertificateRequest]::new(
            'CN=SBB-Fremdtest', $otherKey, [Security.Cryptography.HashAlgorithmName]::SHA256,
            [Security.Cryptography.RSASignaturePadding]::Pkcs1)
        $otherCert = $otherRequest.CreateSelfSigned([DateTimeOffset]::UtcNow.AddMinutes(-5), [DateTimeOffset]::UtcNow.AddHours(1))
        try { Write-SignedIndex $game $otherCert } finally { $otherCert.Dispose() }
        Assert-PackageCheck $game $false 'Fremder Herausgeber abgelehnt'
    } finally { $otherKey.Dispose() }
} finally {
    if ($cert) { $cert.Dispose() }
    $key.Dispose()
    $temp.Delete($true)
}

# Die letzte absichtlich fremde Signatur liefert im Kindprozess Exitcode 1.
# GitHub Actions wertet den letzten Exitcode aus. Nur nach allen bestandenen
# Prüfungen und erfolgreichem Aufräumen meldet dieser Test selbst Erfolg.
exit 0
