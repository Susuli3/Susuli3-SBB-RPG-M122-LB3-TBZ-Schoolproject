#requires -Version 7.6
<#
.SYNOPSIS
    Baut eine unsignierte Kopie des letzten Commits. Der Arbeitsbaum bleibt unverändert.
.DESCRIPTION
    Git liefert ausschliesslich die versionierten Spieldateien. Die Tests und der
    Fensterbau laufen in einem eigenen Verzeichnis ohne Zugang zu Signiergeheimnissen.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidatePattern('^v[0-9]+(\.[0-9]+){1,3}(?:-pakete(?:-[1-9][0-9]*)?)?$')]
    [string]$Tag,
    [string]$OutputDirectory = (Join-Path ([IO.Path]::GetTempPath()) 'SBB-Build'),
    # Für lokale Offline-Builds mit bereits kompiliertem Alpenfenster.
    [string]$RuntimeDirectory
)
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
$root = (Resolve-Path "$PSScriptRoot/../../..").Path
if ((git -C $root rev-parse --show-prefix) -ne '') { throw 'Im Projekt-Repository ausführen.' }
$destination = [IO.Directory]::CreateDirectory($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDirectory))
$archive = Join-Path $destination.FullName "SBB-JRPG-$Tag-unsigned.zip"
if (Test-Path -LiteralPath $archive) { throw "Ausgabedatei existiert bereits: $archive" }

$temp = [IO.Directory]::CreateTempSubdirectory('sbb-build-')
try {
    $stage = Join-Path $temp.FullName 'SBB-JRPG'
    $source = Join-Path $temp.FullName 'source.zip'
    $paths = @(
        'Assets', 'Dokumentation', 'Handbuch', 'Module', 'Sprache', 'Tests',
        'README.md', 'CHANGELOG.md', 'SBB-JRPG-Main.ps1', 'SBB-JRPG-Tests.ps1'
    )
    git -C $root archive --format=zip --output=$source HEAD -- @paths
    [IO.Compression.ZipFile]::ExtractToDirectory($source, $stage)
    $window = Join-Path $stage 'Module/Anzeige/Fenster'
    $runtime = Join-Path $window 'Laufzeit/Avalonia'
    # Versehentlich eingecheckte Binärdateien dürfen den Neubau nicht beeinflussen.
    foreach ($relative in 'Quellcode/bin','Quellcode/obj','FensterStart/bin','FensterStart/obj','Laufzeit/Avalonia') {
        $path = Join-Path $window $relative
        if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path -Recurse -Force }
    }
    if ($RuntimeDirectory) {
        if ($env:GITHUB_ACTIONS -eq 'true') { throw 'CI benötigt einen frischen Fensterbau.' }
        Copy-Item -LiteralPath $RuntimeDirectory -Destination $runtime -Recurse
    } else {
        & (Join-Path $stage 'Module/System/Werkzeuge/Build-Fenster.ps1')
        foreach ($project in 'Quellcode','FensterStart') {
            foreach ($folder in 'bin','obj') {
                $path = Join-Path $window "$project/$folder"
                if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path -Recurse -Force }
            }
        }
    }
    foreach ($file in 'Alpenfenster.dll','FensterStart.dll','Alpenfenster.runtimeconfig.json','Avalonia.Desktop.dll') {
        if (-not (Test-Path -LiteralPath (Join-Path $runtime $file) -PathType Leaf)) {
            throw "Unvollständiges Alpenfenster: $file fehlt."
        }
    }

    foreach ($item in Get-ChildItem -LiteralPath $stage -Force -Recurse) {
        if ($item.Name -match '^(\.git|\.env(\..*)?|saves|backups|bin|obj)$|\.(pfx|p12|pem|key|snk|zip)$' -or $item.LinkType) {
            throw "Unzulässiger Eintrag im Paket: $($item.Name)"
        }
    }
    # Selbsttests legen eigene Saves und Backups an. Nur die entpackte
    # Kontrollkopie verändern und das ZIP erst nach Erfolg freigeben.
    $candidate = Join-Path $temp.FullName 'candidate.zip'
    $check = Join-Path $temp.FullName 'check'
    [IO.Compression.ZipFile]::CreateFromDirectory($stage, $candidate, 'Optimal', $true)
    [IO.Compression.ZipFile]::ExtractToDirectory($candidate, $check)
    Push-Location (Join-Path $check 'SBB-JRPG')
    try { & (Join-Path $PSHOME 'pwsh') -NoProfile -File ./SBB-JRPG-Tests.ps1 -SelfTest }
    finally { Pop-Location }
    # Erst die komplette Entwicklungskopie prüfen. Erst danach das Spiel
    # ohne Testdaten, Entwicklerwerkzeuge und Compilerquellen zusammenstellen.
    . (Join-Path $PSScriptRoot 'Spielpaket/Paket.ps1')
    $player = Join-Path $temp.FullName 'player/SBB-JRPG'
    New-PlayerCopy $stage $player
    Push-Location $player
    try {
        & (Join-Path $PSHOME 'pwsh') -NoProfile -Command {
            $ErrorActionPreference = 'Stop'
            . ./Module/System/Initialisierung.ps1
            $game = New-Game (Get-OfflineRoute)
            if ($null -eq $game.Player) { throw 'Spielstart im Paket fehlgeschlagen.' }
            Write-Host "Spielpaket $(Get-JrpgVersion) offline geladen."
        }
    } finally { Pop-Location }
    [IO.Compression.ZipFile]::CreateFromDirectory($player, $archive, 'Optimal', $true)
    Write-Host "Geprüft und unsigniert: $archive"
} finally {
    # Ein kurzzeitiger Dateizugriff unter Windows darf weder ein geprüftes ZIP
    # verwerfen noch den eigentlichen Fehler eines fehlgeschlagenen Builds verdecken.
    for ($attempt = 1; $attempt -le 6; $attempt++) {
        try {
            $temp.Delete($true)
            break
        } catch [System.IO.DirectoryNotFoundException] {
            break
        } catch [System.IO.IOException], [System.UnauthorizedAccessException] {
            if ($attempt -eq 6) {
                Write-Warning "Temporärer Ordner konnte nicht vollständig gelöscht werden: $($temp.FullName) – $($_.Exception.Message)"
                break
            }
            Start-Sleep -Milliseconds (200 * $attempt)
        }
    }
}
