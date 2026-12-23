#requires -Version 7.6
<#
Gemeinsame Initialisierung für Spiel und Tests, per Dot-Sourcing geladen.
Erst nach der Prüfung bzw. dem Wechsel der PowerShell-Laufzeit aufrufen.
Konfiguriert UTF-8 für die Konsole und importiert das gemeinsame Datenmodul und die acht Spielmodule
in ihrer bestehenden Reihenfolge. Kein separates Spielmodul.
#>

# PowerShell 7 nutzt bereits UTF-8 für neue Textdateien. Die Einstellungen
# betreffen hier zusätzlich die Konsole; ohne Konsolenhost sind sie optional.
$utf8Encoding = [System.Text.UTF8Encoding]::new($false)
$OutputEncoding = $utf8Encoding
try { [Console]::InputEncoding = $utf8Encoding } catch { Write-Verbose ('Konsolenfunktion nicht verfügbar: ' + $_.Exception.Message) }
try { [Console]::OutputEncoding = $utf8Encoding } catch { Write-Verbose ('Konsolenfunktion nicht verfügbar: ' + $_.Exception.Message) }

# Importiere die Modulmanifeste relativ zu Module/System.
$moduleRoot = Split-Path -Parent $PSScriptRoot
# Die Einstellungen lädt der Spielstart bereits vor der Fensterwahl.
# Im Testbetrieb genügt der Import mit den unveränderten Standardwerten.
Import-Module (Join-Path $moduleRoot 'Einstellungen/Einstellungen.psd1') -ErrorAction Stop
$moduleFiles = @(
    'Gemeinsam/Gemeinsam.psd1'
    'Zug\Zug.psd1'
    'Anzeige\Anzeige.psd1'
    'Wirtschaft\Wirtschaft.psd1'
    'Speicher\Speicher.psd1'
    'Strecke\Strecke.psd1'
    'Kampf\Regeln\Regeln.psd1'
    'Kampf\Ablauf\Ablauf.psd1'
    'Depot\Depot.psd1'
)
foreach ($relativePath in $moduleFiles) {
    $modulePath = Join-Path $moduleRoot $relativePath
    if (-not (Test-Path -LiteralPath $modulePath -PathType Leaf)) {
        throw ('Fehlendes PowerShell-Modulmanifest: ' + $modulePath)
    }
    Import-Module $modulePath -ErrorAction Stop -DisableNameChecking
}
