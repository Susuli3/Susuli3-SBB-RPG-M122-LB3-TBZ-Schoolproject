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
    [ValidatePattern('^v[0-9]+(\.[0-9]+){1,3}$')]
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
    $cer = Join-Path $output.FullName 'SBB-JRPG-Release.cer'
    [IO.File]::WriteAllBytes($cer, $public.RawData)
    Copy-Item -LiteralPath $cer -Destination $game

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
    foreach ($script in $scripts) {
        $signature = Set-AuthenticodeSignature -LiteralPath $script.FullName @options
        if ($signature.Status -ne 'Valid') { throw "$($script.Name): $($signature.StatusMessage)" }
    }

    # Nur das fertige, erneut entpackte ZIP zählt. Keine Spielskripte mit Secrets ausführen.
    $name = "SBB-JRPG-$Tag.zip"
    $zip = Join-Path $output.FullName $name
    [IO.Compression.ZipFile]::CreateFromDirectory($game, $zip, 'Optimal', $true)
    $check = Join-Path $work.FullName 'check'
    [IO.Compression.ZipFile]::ExtractToDirectory($zip, $check)
    $files = @(Get-Scripts $check)
    if ($files.Count -ne $scripts.Count) { throw 'Skriptanzahl stimmt nicht überein.' }
    foreach ($file in $files) {
        $sig = Get-AuthenticodeSignature -LiteralPath $file.FullName
        if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.GetCertHashString('SHA256') -ne $pin -or
            ($env:SIGNING_TIMESTAMP_URL -and -not $sig.TimeStamperCertificate)) {
            throw "Signaturprüfung fehlgeschlagen: $($file.Name)"
        }
    }
    $hash = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash
    "$hash  $name" | Set-Content -LiteralPath "$zip.sha256" -Encoding ascii
    "$pin  SBB-JRPG-Release.cer" | Set-Content -LiteralPath "$cer.sha256" -Encoding ascii
    Write-Host "$($files.Count) PowerShell-Dateien geprüft. Zertifikat SHA-256: $pin"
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
