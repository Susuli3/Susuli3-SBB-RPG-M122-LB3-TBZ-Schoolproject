#requires -Version 7.6
# Prüft die interne Aufteilung und die Modulmanifeste.

function Run-ProjectStructureTests {
    Show-Subsection 'PROJEKTSTRUKTUR'
    $projectRoot = Split-Path -Parent $PSScriptRoot
    # Neue Komponenten gehören zu den vorhandenen Fachbereichen.
    foreach ($obsolete in @('Daten','Grafik','Konfiguration','Laufzeit','Oberflaeche','Schemas','Werkzeuge')) {
        Assert-True (-not (Test-Path -LiteralPath (Join-Path $projectRoot $obsolete) -PathType Container)) ("Kein zusätzlicher Projektordner: " + $obsolete)
    }
    $requiredFiles = @(
        'Module/Anzeige/Fenster/Quellcode/Spiel.axaml'
        'Module/Anzeige/Fenster/Quellcode/Start-Fenster.ps1'
        'Module/Anzeige/Fenster/FensterStart/FensterStart.csproj'
        'Module/Einstellungen/Konfiguration/Standard.json'
        'Module/System/Werkzeuge/Build-Fenster.ps1'
        'Module/System/Werkzeuge/Build-Daten.ps1'
        'Module/Strecke/Daten/Import/Bahnpost.railml'
        'Assets/Oberflaeche/Titel.xml'
        'Assets/Oberflaeche/Schemas/Ansicht.xsd'
        'Handbuch/Struktur.json'
        'Handbuch/Bibliothek.md'
        'Handbuch/Gemeinsam/NiederlageUndWiederherstellung.md'
        'Sprache/de-CH/Kampf.json'
        'Module/Gemeinsam/MarkdownDaten.ps1'
        'Handbuch/Navigation.json'
        'Module/Anzeige/Handbuch/HandbuchDaten.ps1'
        'Module/Anzeige/Handbuch/HandbuchNavigation.ps1'
        'Module/Anzeige/Handbuch/Handbuch.ps1'
        'Module/Anzeige/Konsole/BildschirmLayout.ps1'
        'Module/Anzeige/Navigation/Tastatur.ps1'
        'Module/Anzeige/Konsole/ZugArt.ps1'
        'Module/Anzeige/Konsole/VisualDaten.ps1'
        'Module/Anzeige/Konsole/Produktansicht.ps1'
        'Assets/Themes/Standard.json'
        'Assets/Animationen/Kampf.xml'
        'Assets/Animationen/Kampf.xsd'
        'Assets/Sprites/Kompakt/LokRechts.txt'
        'Tests/Visualisierung.ps1'
        'Tests/Dokumentation.ps1'
        'Tests/Weltkarte.ps1'
        'Module/System/Spielstart/Weltkarte.ps1'
        'Assets/Karten/Schweiz.txt'
        'Assets/Sprites/Produkte/Doppelstockwagen.txt'
        'Assets/Sprites/Produkte/Billetkontrolle.txt'
        'Assets/Sprites/Produkte/BahnhofJoker.txt'
        'Assets/Sprites/Produkte/ZugEvolution.txt'
        'Assets/Sprites/Produkte/Traktionsantrieb.txt'
        'Assets/Sprites/Detail/Produkte/Traktionsantrieb.txt'
        'Assets/Karten/Palette.json'
        'Assets/Karten/Palette.schema.json'
        'Dokumentation/CODE-GUIDE.html'
        'Dokumentation/CODE-GUIDE.css'
        'Dokumentation/CODE-GUIDE.js'
        'Module/Anzeige/Archiv/Archiv.ps1'
        'Module/Anzeige/Archiv/Quellen.ps1'
        'Module/Anzeige/Archiv/Aktenfenster.ps1'
        'Module/Anzeige/Archiv/Lesemodus.ps1'
        'Module/Anzeige/Konsole/DetailPixel.ps1'
        'Assets/Sprites/Archiv/Terminal.txt'
        'Module/Kampf/Ablauf/Kampfauswahl.ps1'
        'Module/Kampf/Ablauf/Kampfphasen.ps1'
        'Module/Kampf/Ablauf/SpielerAktionen.ps1'
        'Module/Kampf/Ablauf/AktionsErgebnis.ps1'
        'Module/Depot/Shop/KaufAktionen.ps1'
        'Tests/Kampfphasen.ps1'
        'Module/System/VollbildStart.ps1'
        'Module/System/Spielstart/SpielstandAuswahl.ps1'
        'Module/System/Spielstart/FahrtenMenue.ps1'
        'Module/Depot/Shop/KaufMenue.ps1'
        'Module/Speicher/SpielstandLesen.ps1'
        'Module/Speicher/SpielstandSchreiben.ps1'
        'Tests/Selbsttest.ps1'
        'Tests/Demo.ps1'
    )
    foreach ($relativePath in $requiredFiles) {
        Assert-True (Test-Path -LiteralPath (Join-Path $projectRoot $relativePath) -PathType Leaf) ('Datei vorhanden: ' + $relativePath)
    }
    foreach ($powerShellFile in Get-ChildItem -LiteralPath $projectRoot -Recurse -File | Where-Object { $_.Extension -in @('.ps1', '.psm1', '.psd1') }) {
        # Genau eine UTF-8-Signatur (ein doppelter BOM beschädigt #requires).
        $bytes = [System.IO.File]::ReadAllBytes($powerShellFile.FullName)
        $prefix = [Convert]::ToHexString($bytes, 0, [Math]::Min(6, $bytes.Length))
        Assert-True ($prefix.StartsWith('EFBBBF') -and $prefix -ne 'EFBBBFEFBBBF') ('UTF-8 mit genau einem BOM: ' + $powerShellFile.FullName)
        $tokens = $null
        $parseErrors = $null
        [void][System.Management.Automation.Language.Parser]::ParseFile($powerShellFile.FullName, [ref]$tokens, [ref]$parseErrors)
        Assert-True (@($parseErrors).Count -eq 0) ('PowerShell-Syntax: ' + $powerShellFile.Name)
    }
    $moduleDirectory = Join-Path $projectRoot 'Module'
    $moduleImplementations = @(Get-ChildItem -LiteralPath $moduleDirectory -Recurse -File -Filter '*.psm1')
    foreach ($moduleImplementation in $moduleImplementations) {
        $manifestPath = [System.IO.Path]::ChangeExtension($moduleImplementation.FullName, '.psd1')
        $manifestData = Import-PowerShellDataFile -LiteralPath $manifestPath
        foreach ($relativePath in $manifestData.FileList) {
            Assert-True (Test-Path -LiteralPath (Join-Path $moduleImplementation.DirectoryName $relativePath) -PathType Leaf) ('Manifestdatei: ' + $relativePath)
        }
    }
}
