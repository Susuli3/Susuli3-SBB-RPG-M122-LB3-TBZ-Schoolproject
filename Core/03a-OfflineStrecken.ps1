#requires -Version 5.1
<#
OFFLINE-STRECKEN (SIMULIERTE DATEN)

Dieses Skript enthält nur Strecken, die ohne Internetverbindung funktionieren.
Die Funktion Offline-Route gibt ein vollständiges Streckenobjekt zurück.

Sie wird verwendet, wenn:
  - Main.ps1 mit -Offline startet, ODER
  - der API-Abruf in Get-Route fehlschlägt.

New-Stage kommt aus 03-StreckenUndAPI.ps1. Der Loader lädt zuerst
03-StreckenUndAPI.ps1 und danach diese Datei.

Zum Anpassen einer Strecke: Namen, Bahnhof (true/false),
Verspätung (Minuten), Auslastungsstufe und Baustelle (true/false)
in den New-Stage-Aufrufen unten bearbeiten.
#>
# Offline-Route: Liefert drei bewusst simulierte Etappen, die ohne Internet testbar sind.
function Offline-Route {
    [pscustomobject]@{
        Source = 'OFFLINE / SIMULIERT'; Category = 'IR'; Formation = @(); FormationSource = 'SIMULIERT'
        Stages = @(
            (New-Stage 'Zürich HB (Bahnhof)' $true 2 2 $false),
            (New-Stage 'Freie Strecke (Baustelle)' $false 5 3 $true),
            (New-Stage 'Olten (Bahnhof)' $true 0 1 $false)
        )
    }
}


