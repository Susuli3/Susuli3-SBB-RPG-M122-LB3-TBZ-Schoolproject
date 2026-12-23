#requires -Version 5.1
<#
SBB JRPG - Automatische Selbsttests und Demo (PowerShell 7.6, v0.25)

Run:
    .\SBB-JRPG-Tests.ps1 -SelfTest  # Prueft alle Spielregeln automatisch
    .\SBB-JRPG-Tests.ps1            # Gleiche Tests ohne Parameter
    .\SBB-JRPG-Tests.ps1 -Demo      # Zeigt die Mechaniken ohne Eingaben

Alle Tests nutzen die echten Funktionen aus den über Module/System/Initialisierung.ps1 geladenen Modulen.
Test- und Demo-Spielstaende sind von normalen Spielstaenden getrennt.
Module/ muss ebenfalls im Projektordner liegen.
#>
[CmdletBinding()]
param(
    [switch]$Demo,
    [switch]$Balance, # Reproduzierbare Kampfsimulationen, keine echten Spielstände.
    [switch]$Career,  # Durchgehende Laufbahnen ab CHF 0.
    [string]$SimulationOutput = '',
    [switch]$Archive, # Direkter Zugang zur technischen Bibliothek.
    [switch]$VisualDemo, # Native CUI-Vorschau ohne Spielstand.
    [switch]$SelfTest, # Preserved explicit test flag; tests also run by default.
    [string]$SavePath = ''
)

# Der Einstieg bleibt absichtlich mit Windows PowerShell 5.1 parsbar.
# Erst nach dem Laufzeitwechsel werden die PowerShell-7-Module geladen.
$version = $PSVersionTable.PSVersion
if ($version.Major -lt 7 -or ($version.Major -eq 7 -and $version.Minor -lt 6)) {
    & (Join-Path $PSScriptRoot 'Module/System/PowerShellStart.ps1') `
        -EntryPath $PSCommandPath -EntryParameters $PSBoundParameters
    exit $LASTEXITCODE
}

$ErrorActionPreference = 'Stop'
$script:TestProjectRoot = $PSScriptRoot

# Gemeinsame Initialisierung: UTF-8 und Spielmodule.
. (Join-Path $PSScriptRoot 'Module/System/Initialisierung.ps1')
if ($Archive) { Show-DeveloperArchive; return }
if ($Balance -or $Career) {
    # Kein normales Save wird in Simulationen gelesen oder geschrieben.
    if ($Balance -and $Career) { throw 'Bitte -Balance und -Career getrennt ausführen.' }
    . (Join-Path $PSScriptRoot 'Tests/Balance.ps1')
    if (-not $SimulationOutput) {
        $name = if ($Career) { 'SBB-JRPG-Karriere-lokal.csv' } else { 'SBB-JRPG-Balance-lokal.csv' }
        $SimulationOutput = Join-Path ([System.IO.Path]::GetTempPath()) $name
    }
    if ($Career) {
        . (Join-Path $PSScriptRoot 'Tests/KarriereSimulation.ps1')
        Disable-SimulationSaves
        @(foreach ($seed in 11..16) { Invoke-CareerSimulation $seed }) |
            Export-Csv -LiteralPath $SimulationOutput -NoTypeInformation
    } else {
        Run-BalanceWorker (Join-Path $PSScriptRoot 'Tests/BalanceFaelle.json') $SimulationOutput
    }
    Write-Host ('Simulation abgeschlossen: ' + $SimulationOutput)
    return
}
if ($VisualDemo) {
    . (Join-Path $PSScriptRoot 'Tests/VisualDemo.ps1')
    Run-VisualDemo
    return
}

. (Join-Path $PSScriptRoot 'Tests\Regression.ps1')
. (Join-Path $PSScriptRoot 'Tests\BuilderUndGesundheit.ps1')
. (Join-Path $PSScriptRoot 'Tests\HalteplanUndFormation.ps1')
. (Join-Path $PSScriptRoot 'Tests\SpielablaufUndBelohnungen.ps1')
. (Join-Path $PSScriptRoot 'Tests\WirtschaftUndFaehigkeiten.ps1')
. (Join-Path $PSScriptRoot 'Tests\Benutzerfreundlichkeit.ps1')
. (Join-Path $PSScriptRoot 'Tests/PowerShell76.ps1')
. (Join-Path $PSScriptRoot 'Tests/Spielhandbuch.ps1')
. (Join-Path $PSScriptRoot 'Tests/Projektstruktur.ps1')
. (Join-Path $PSScriptRoot 'Tests/Visualisierung.ps1')
. (Join-Path $PSScriptRoot 'Tests/Kampfphasen.ps1')
. (Join-Path $PSScriptRoot 'Tests/Dokumentation.ps1')
. (Join-Path $PSScriptRoot 'Tests/Weltkarte.ps1')

. (Join-Path $PSScriptRoot 'Tests/TestHilfen.ps1')
. (Join-Path $PSScriptRoot 'Tests/Selbsttest.ps1')
. (Join-Path $PSScriptRoot 'Tests/Demo.ps1')

# ---------- Test runner ----------
# Beim Start ohne Parameter (z. B. ueber 'Mit PowerShell ausfuehren') bleibt
# das Fenster nach den Tests offen, damit Ergebnisse und Fehler lesbar sind.
# Explizite -SelfTest- und -Demo-Aufrufe bleiben fuer automatische Tests
# ohne Warteschleife nutzbar.
$pauseAfterTests = (-not $SelfTest.IsPresent) -and (-not $Demo.IsPresent)
$testsFailed = $false
$testDirectory = $null

try {
    # Ein eigener Pfad pro Selbsttest verhindert konkurrierende Backups und
    # lässt das Repository auch nach einem abgebrochenen Test unverändert.
    if ([string]::IsNullOrWhiteSpace($SavePath)) {
        if ($Demo) { $SavePath = Join-Path $PSScriptRoot 'SBB-JRPG-demo.json' }
        else {
            $testDirectory = [IO.Directory]::CreateTempSubdirectory('sbb-selftest-')
            $SavePath = Join-Path $testDirectory.FullName 'SBB-JRPG-selftest.json'
        }
    }
    $script:SaveFile = $SavePath
    Set-SaveFile $SavePath
    if ($Demo) {
        Run-Demo
    }
    else {
        Run-SelfTest
    }
}
catch {
    Write-Host ('TEST-FEHLER: ' + $_.Exception.Message) -ForegroundColor Red
    Write-Host ('Ort: ' + $_.ScriptStackTrace) -ForegroundColor DarkGray
    $testsFailed = $true
}
finally {
    if ($null -ne $testDirectory) { $testDirectory.Delete($true) }
    if ($pauseAfterTests) {
        Write-Host ''
        [void](Read-Host 'Tests beendet. Mit Enter Fenster schliessen')
    }
}

if ($testsFailed) {
    exit 1
}
