#requires -Version 7.6
# Angepasste Spielkopie erstellen. Die vollständigen Quellen wurden zuvor getestet.
function New-PlayerCopy([string]$Source, [string]$Target) {
    [void](New-Item -ItemType Directory -Path $Target)
    foreach ($path in 'Assets','Handbuch','Sprache','Module','SBB-JRPG-Main.ps1','README.md','CHANGELOG.md') {
        Copy-Item -LiteralPath (Join-Path $Source $path) -Destination $Target -Recurse -Force
    }
    # Der verborgene Lesemodus verwendet diese drei Dokumente direkt.
    $docs = New-Item -ItemType Directory -Path (Join-Path $Target 'Dokumentation')
    Copy-Item -LiteralPath (Join-Path $Source 'Dokumentation/CODE-GUIDE.html') -Destination $docs.FullName
    foreach ($part in 'Module/System/Werkzeuge','Module/Anzeige/Fenster/FensterStart') {
        Remove-Item -LiteralPath (Join-Path $Target $part) -Recurse -Force
    }
    $window = Join-Path $Target 'Module/Anzeige/Fenster'
    Get-ChildItem -LiteralPath "$window/Quellcode" -Force |
        Where-Object Name -ne 'Start-Fenster.ps1' | Remove-Item -Recurse -Force
    Get-ChildItem -LiteralPath "$window/Laufzeit" -Recurse -File -Filter '*.pdb' | Remove-Item -Force
    Copy-Item -LiteralPath "$PSScriptRoot/SPIELEN.txt" -Destination $Target

    foreach ($name in 'Module/System/Initialisierung.ps1','Module/Anzeige/Fenster/Quellcode/Start-Fenster.ps1',
        'Module/Anzeige/Fenster/Laufzeit/Avalonia/Alpenfenster.dll','Assets/Animationen/Kampf.xml') {
        if (-not (Test-Path -LiteralPath (Join-Path $Target $name) -PathType Leaf)) { throw "Im Spiel fehlt $name" }
    }
}

# Die leere Zuweisung existiert ausschliesslich im Entwicklungsstand.
# Dieselbe Bindung wird im Signierjob und mit einem flüchtigen Testzertifikat verwendet.
function Set-PlayerSigner {
    param([string]$Game, [ValidatePattern('^[0-9A-F]{64}$')][string]$Pin)
    $entry = Join-Path $Game 'SBB-JRPG-Main.ps1'
    $source = Get-Content -LiteralPath $entry -Raw -Encoding utf8
    $marker = '$packagePin = ' + "''"
    if ([regex]::Matches($source, [regex]::Escape($marker)).Count -ne 1) {
        throw 'Der Platzhalter für den Herausgeber fehlt oder ist nicht eindeutig.'
    }
    $source.Replace($marker, ('$packagePin = ' + "'$Pin'")) |
        Set-Content -LiteralPath $entry -NoNewline -Encoding utf8BOM
}

# Das Verzeichnis wird erst NACH Authenticode gebildet, damit die Signaturen
# selbst in den Prüfwert einfliessen. Die CMS-Datei enthält das öffentliche Zertifikat.
function Get-PackageIndex([string]$Game) {
    $lines = foreach ($file in Get-ChildItem -LiteralPath $Game -Recurse -Force -File) {
        $name = [IO.Path]::GetRelativePath($Game,$file.FullName).Replace('\','/')
        if ($name -eq 'Module/System/Paket.p7m') { continue }
        if ($name -eq 'Start.ps1' -or $file.Extension -eq '.exe') { throw "Unerwarteter Starter – $name" }
        if ($file.LinkType -or $name -match '[\r\n]') { throw "Unzulässiger Eintrag – $name" }
        (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash + '  ' + $name
    }
    [Array]::Sort($lines, [StringComparer]::Ordinal)
    return $lines -join [char]10
}

function Write-SignedIndex([string]$Game, [Security.Cryptography.X509Certificates.X509Certificate2]$Certificate) {
    $data = [Text.Encoding]::UTF8.GetBytes((Get-PackageIndex $Game))
    $content = [Security.Cryptography.Pkcs.ContentInfo]::new($data)
    $packet = [Security.Cryptography.Pkcs.SignedCms]::new($content)
    $signer = [Security.Cryptography.Pkcs.CmsSigner]::new($Certificate)
    $signer.IncludeOption = 'EndCertOnly'
    $signer.DigestAlgorithm = [Security.Cryptography.Oid]::new('2.16.840.1.101.3.4.2.1')
    $packet.ComputeSignature($signer,$true)
    [IO.File]::WriteAllBytes((Join-Path $Game 'Module/System/Paket.p7m'),$packet.Encode())
}

# ZIP und gzip-komprimiertes TAR stammen aus genau derselben Spielkopie.
function New-PlayerArchives([string]$Game,[string]$OutputDirectory,[string]$Tag) {
    $base = Join-Path $OutputDirectory "SBB-JRPG-$Tag"
    [IO.Compression.ZipFile]::CreateFromDirectory($Game, "$base.zip", 'Optimal', $true)
    $stream = [IO.File]::Open("$base.tar.gz", 'CreateNew', 'Write')
    try {
        $gzip = [IO.Compression.GZipStream]::new($stream, [IO.Compression.CompressionLevel]::Optimal, $true)
        try { [System.Formats.Tar.TarFile]::CreateFromDirectory($Game, $gzip, $true) }
        finally { $gzip.Dispose() }
    } finally { $stream.Dispose() }
}

function Expand-PlayerArchive([string]$Path,[string]$Destination) {
    [void][IO.Directory]::CreateDirectory($Destination)
    if ($Path.EndsWith('.zip')) {
        [IO.Compression.ZipFile]::ExtractToDirectory($Path, $Destination)
    } else {
        $stream = [IO.File]::OpenRead($Path)
        try {
            $gzip = [IO.Compression.GZipStream]::new($stream, [IO.Compression.CompressionMode]::Decompress)
            try { [System.Formats.Tar.TarFile]::ExtractToDirectory($gzip, $Destination, $false) }
            finally { $gzip.Dispose() }
        } finally { $stream.Dispose() }
    }
    return Join-Path $Destination 'SBB-JRPG'
}
