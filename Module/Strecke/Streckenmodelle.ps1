#requires -Version 5.1
<#
Streckenmodelle.ps1 - Live-Fahrplan, Offline-Daten und Gegnerformationen. Nur hier gibt es HTTP-Aufrufe.
Diese Datei wird nur von Strecke.psm1 geladen. Nicht direkt starten.
#>

# New-Stage: Erstellt ein einzelnes Strecken-Objekt mit Station/Verspätung/Belegung/Baustelle.
function New-Stage([string]$Name, [bool]$Station, [int]$Delay, [int]$Occupancy, [bool]$Construction) {
    [pscustomobject]@{ Name = $Name; Station = $Station; Delay = $Delay; Occupancy = $Occupancy; Construction = $Construction }
}

