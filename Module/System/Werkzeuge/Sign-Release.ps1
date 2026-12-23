#requires -Version 7.6
using namespace System.Security.Cryptography.X509Certificates
<#
.SYNOPSIS
    Signiert eine geprüfte Kopie auf einem kurzlebigen Windows-Runner.
    Der private Schlüssel wird weder ins Projekt noch ins ZIP geschrieben.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidatePattern('^v[0-9]+(\.[0-9]+){1,3}(?:-pakete)?$')]
    [string]$Tag,
    [Parameter(Mandatory)][string]$InputDirectory,
    [Parameter(Mandatory)][string]$OutputDirectory
)
$ErrorActionPreference = 'Stop'
if (-not $IsWindows -or $env:GITHUB_ACTIONS -ne 'true' -or $env:RUNNER_ENVIRONMENT -ne 'github-hosted') {
    throw 'Nur für den GitHub-gehosteten Windows-Runner vorgesehen.'
}
if ($env:GITHUB_REF -cne "refs/tags/$Tag" -or $env:SIGNING_SHA256 -notmatch '^[0-9A-F]{64}$') {
    throw 'Tag oder erwarteter SHA-256-Fingerabdruck fehlt.'
}
if (-not $env:SIGNING_PASSWORD -or -not $env:SIGNING_CERTIFICATE) {
    throw 'Die Secrets der Umgebung release fehlen.'
}

function Get-Scripts([string]$Directory) {
    Get-ChildItem -LiteralPath $Directory -File -Recurse -Force |
        Where-Object Extension -In '.ps1','.psm1','.psd1'
}

$work = [IO.Directory]::CreateTempSubdirectory('sbb-sign-')
$store = $null
$added = $false
$cert = $null
$public = $null
try {
    # Das PFX-Passwort und die Zertifikatsbytes bleiben auf diesen Schritt begrenzt.
    $bytes = [Convert]::FromBase64String($env:SIGNING_CERTIFICATE)
    try {
        $cert = [X509CertificateLoader]::LoadPkcs12($bytes, $env:SIGNING_PASSWORD, [X509KeyStorageFlags]::UserKeySet)
    } finally {
        [Array]::Clear($bytes)
        $env:SIGNING_CERTIFICATE = $null
        $env:SIGNING_PASSWORD = $null
    }
    $now = Get-Date
    $pin = $cert.GetCertHashString('SHA256')
    $extensions = $cert.Extensions
    $purposes = @($extensions['2.5.29.37'].EnhancedKeyUsages | ForEach-Object Value)
    if ($pin -ne $env:SIGNING_SHA256 -or -not $cert.HasPrivateKey -or
        $now -lt $cert.NotBefore -or $now -ge $cert.NotAfter -or
        $purposes.Count -ne 1 -or $purposes[0] -ne '1.3.6.1.5.5.7.3.3' -or
        $extensions['2.5.29.19'].CertificateAuthority -or $cert.Subject -ne $cert.Issuer) {
        throw 'Erwartet wird das hinterlegte, gültige, selbstsignierte Code-Signing-Zertifikat.'
    }
    $public = [X509CertificateLoader]::LoadCertificate($cert.RawData)
    $source = Join-Path $InputDirectory "SBB-JRPG-$Tag-unsigned.zip"
    $stage = Join-Path $work.FullName 'stage'
    [IO.Compression.ZipFile]::ExtractToDirectory($source, $stage)
    $game = Join-Path $stage 'SBB-JRPG'
    $scripts = @(Get-Scripts $game)
    if ($scripts.Count -eq 0 -or -not (Test-Path -LiteralPath "$game/SBB-JRPG-Main.ps1")) {
        throw 'Kein vollständiges Spielpaket.'
    }
    $output = New-Item -ItemType Directory -Path $OutputDirectory -Force
    . (Join-Path $PSScriptRoot 'Spielpaket/Paket.ps1')
    $start = Join-Path $game 'Start.ps1'
    $template = Get-Content -LiteralPath $start -Raw -Encoding utf8
    if (-not $template.Contains('__SIGNING_SHA256__')) { throw 'Fingerabdruck im Einstieg fehlt.' }
    $template.Replace('__SIGNING_SHA256__',$pin) | Set-Content -LiteralPath $start -NoNewline -Encoding utf8BOM
    $launcher = Join-Path $game 'Spiel starten.exe'
    & (Join-Path $PSScriptRoot 'Spielpaket/Build-Start.ps1') -Tag $Tag -Pin $pin -OutputFile $launcher

    # Windows prüft Authenticode gegen den lokalen Speicher. Nur auf der
    # isolierten VM kurzzeitig dem geprüften öffentlichen Zertifikat vertrauen.
    $store = [X509Store]::new('Root', 'LocalMachine')
    $store.Open([OpenFlags]::ReadWrite)
    if (-not $store.Certificates.Contains($public)) {
        $store.Add($public)
        $added = $true
    }
    $options = @{ Certificate = $cert; HashAlgorithm = 'SHA256'; IncludeChain = 'Signer' }
    if ($env:SIGNING_TIMESTAMP_URL) { $options.TimestampServer = $env:SIGNING_TIMESTAMP_URL }
    foreach ($script in ($scripts + @(Get-Item -LiteralPath $launcher))) {
        $signature = Set-AuthenticodeSignature -LiteralPath $script.FullName @options
        if ($signature.Status -ne 'Valid') { throw "$($script.Name): $($signature.StatusMessage)" }
    }

    # Die signierte Liste enthält alle fertigen Nutzdateien einschliesslich Starter.
    # Die beiden gepackten Kopien werden getrennt geprüft. Keine davon ausführen.
    Write-SignedIndex $game $cert
    # Nur die öffentlichen Dateinamen tragen ausschliesslich die Spielversion.
    $version = ($Tag -split '-', 2)[0]
    New-PlayerArchives $game $output.FullName $version
    $index = Get-PackageIndex $game
    $meta = [ordered]@{
        Tag = $Tag
        Signer = $pin
        Launcher = (Get-FileHash -LiteralPath $launcher -Algorithm SHA256).Hash
    }
    foreach ($extension in 'zip','tar.gz') {
        $archive = Join-Path $output.FullName "SBB-JRPG-$version.$extension"
        $copy = Expand-PlayerArchive $archive (Join-Path $work.FullName $extension)
        $cms = [Security.Cryptography.Pkcs.SignedCms]::new()
        $cms.Decode([IO.File]::ReadAllBytes((Join-Path $copy 'Module/System/Paket.p7m')))
        $cms.CheckSignature($true)
        if ($cms.SignerInfos.Count -ne 1 -or $cms.SignerInfos[0].Certificate.GetCertHashString('SHA256') -ne $pin -or
            [Text.Encoding]::UTF8.GetString($cms.ContentInfo.Content) -cne $index -or (Get-PackageIndex $copy) -cne $index) {
            throw "Inhalt oder Signatur stimmt nicht – $archive"
        }
        $files = @(Get-Scripts $copy) + @(Get-Item -LiteralPath (Join-Path $copy 'Spiel starten.exe'))
        if ($files.Count -ne ($scripts.Count + 1)) { throw 'Dateianzahl stimmt nicht überein.' }
        foreach ($file in $files) {
            $sig = Get-AuthenticodeSignature -LiteralPath $file.FullName
            if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.GetCertHashString('SHA256') -ne $pin -or
                ($env:SIGNING_TIMESTAMP_URL -and -not $sig.TimeStamperCertificate)) {
                throw "Signaturprüfung fehlgeschlagen – $($file.Name)"
            }
        }
        $meta[$extension] = (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash
        Write-Host "$extension – $($files.Count) Authenticode-Signaturen und alle Nutzdateien bestätigt."
    }
    # Nur interner Datenaustausch zwischen zwei Jobs, kein zusätzlicher Download.
    $meta | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $output.FullName 'release.json') -Encoding utf8
} finally {
    try { if ($added) { $store.Remove($public) } }
    finally {
        # Bei einem frühen Abbruch sind eventuell erst einzelne Objekte vorhanden.
        if ($null -ne $store)  { $store.Dispose() }
        if ($null -ne $public) { $public.Dispose() }
        if ($null -ne $cert)   { $cert.Dispose() }
        $work.Delete($true)
    }
}
