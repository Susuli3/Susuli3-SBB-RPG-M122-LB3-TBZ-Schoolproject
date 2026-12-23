#requires -Version 7.6
<#
.SYNOPSIS
    Prüft die Arbeitskopie aller von Git erfassten Dateien vor dem Build.
.DESCRIPTION
    Optional entsteht ausserhalb des Projekts eine CSV-Datei für die Durchsicht.
    Die Prüfung lädt weder das Spiel noch Signierschlüssel.
#>
[CmdletBinding()]
param([string]$Inventar)
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
$root = (Resolve-Path "$PSScriptRoot/../../..").Path
if ((git -C $root rev-parse --show-prefix) -ne '') { throw 'Git-Repository im Projektordner erforderlich.' }
$paths = @(git -C $root -c core.quotepath=false ls-files)

function Get-FilePurpose([string]$Path) {
    $name = [IO.Path]::GetFileNameWithoutExtension($Path)
    # Spezialfälle stehen vor den allgemeinen Regeln zum Dateityp.
    switch -Regex ($Path) {
        '^\.github/'                 { return "GitHub Actions – $name" }
        '^\.gitignore$'             { return 'Lokale Dateien vom Commit ausschliessen' }
        '^Dokumentation/Archiv/Tests/' { return "Früheres Testprotokoll – $name" }
        '^Dokumentation/Archiv/'     { return "Versionsbericht – $name" }
        '^Handbuch/'                { return "Spielhilfe – $name" }
        '/Lizenzen/'                { return "Lizenzhinweis – $name" }
        '\.schema\.json$|\.xsd$'    { return "Datenprüfung – $name" }
        '^Sprache/'                 { return "Spieltexte (de-CH) – $name" }
        '/Sprites/Detail/'          { return "Detailmaske – $name" }
        '/Sprites/'                 { return "Zeichenbild – $name" }
        '^Assets/'                  { return "Darstellung – $name" }
        '\.psd1$'                   { return "Modulmanifest und öffentliche Schnittstelle – $name" }
        '\.psm1$'                   { return "Modul laden – $name" }
        '^Tests/.*\.csv$'           { return "Gespeichertes Simulationsergebnis – $name" }
        '^Tests/'                   { return "Test oder Testdaten – $name" }
        '\.ps1$'                    { return "PowerShell – $name" }
        '\.(cs|csproj|axaml)$'      { return "Optionales Alpenfenster – $name" }
        '^Module/.+\.(xml|json|scxml|railml)$' { return "Spieldaten – $name" }
        default                     { return "Dokumentation – $name" }
    }
}

# Statische Importpfade der Moduldateien auflösen. Keine Spielmodule ausführen.
$graph = @{}
$rows = foreach ($path in $paths) {
    $file = Get-Item -Force -LiteralPath (Join-Path $root $path)
    $area = $path.Split('/')[0]
    if ($area -in 'Module','Assets','Dokumentation') { $area += '/' + $path.Split('/')[1] }
    if (-not $path.Contains('/')) { $area = 'Projekt' }
    $functions = @()
    if ($file.Extension -in '.ps1','.psm1') {
        $tokens = $errors = $null
        $ast = [System.Management.Automation.Language.Parser]::ParseFile($file.FullName,[ref]$tokens,[ref]$errors)
        if ($errors) { throw "Syntaxfehler in $path – $errors" }
        $functions = $ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $false)
        if ($file.Extension -eq '.psm1') {
            $imports = $ast.FindAll({ param($node)
                $node -is [System.Management.Automation.Language.CommandAst] -and $node.GetCommandName() -eq 'Import-Module'
            }, $true)
            $graph[$file.BaseName] = @(foreach ($command in $imports) {
                # Im Projekt stehen Abhängigkeiten als literale Pfade zu .psd1-Dateien.
                if ($command.Extent.Text -notmatch "'([^']+\.psd1)'") { throw "Unklarer Modulimport in $path" }
                $manifest = Get-Item -LiteralPath (Join-Path $file.DirectoryName $Matches[1])
                $manifestPath = [IO.Path]::GetRelativePath($root,$manifest.FullName).Replace('\','/')
                if ($manifestPath -notin $paths) { throw "Manifest fehlt in Git – $manifestPath" }
                $manifest.BaseName
            })
        }
    }
    [pscustomobject]@{
        Pfad = $path
        Bereich = $area
        Aufgabe = Get-FilePurpose $path
        Funktionen = $functions.Name -join ', '
        Bytes = $file.Length
        SHA256 = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
    }
}
$duplicates = @($rows | Group-Object SHA256 | Where-Object Count -gt 1)
foreach ($group in $duplicates) { Write-Warning ('Inhaltsgleich: ' + ($group.Group.Pfad -join ', ')) }

# Pro Durchgang nur Module entfernen, deren Abhängigkeiten schon geprüft sind.
$pending = @($graph.Keys)
$resolved = @()
while ($pending.Count) {
    $ready = @(foreach ($name in $pending) {
        $missing = @($graph[$name] | Where-Object { $_ -notin $resolved })
        if (-not $missing.Count) { $name }
    })
    if (-not $ready.Count) { throw ('Zyklus oder fehlendes Modul bei ' + ($pending -join ', ')) }
    foreach ($name in ($ready | Sort-Object)) {
        Write-Host ("{0} lädt [{1}]" -f $name, ($graph[$name] -join ', '))
    }
    $resolved += $ready
    $pending = @($pending | Where-Object { $_ -notin $resolved })
}
if ($Inventar) {
    $outPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Inventar)
    if ([IO.Path]::GetRelativePath($root,$outPath) -notmatch '^\.\.[\\/]' -and
        [IO.Path]::GetPathRoot($root) -eq [IO.Path]::GetPathRoot($outPath)) {
        throw 'Das Inventar ausserhalb des Projekts ablegen.'
    }
    $rows | Export-Csv -LiteralPath $outPath -Encoding utf8BOM -Delimiter ';' -NoTypeInformation -NoClobber
}
if ($duplicates.Count) { throw "$($duplicates.Count) Gruppen mit identischen Dateien." }
Write-Host "$($rows.Count) Git-Dateien, keine identischen Inhalte. $($graph.Count) Module ohne Importzyklen."
