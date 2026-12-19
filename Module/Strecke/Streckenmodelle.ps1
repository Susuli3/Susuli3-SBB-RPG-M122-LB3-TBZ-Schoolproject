#requires -Version 7.6
<#
Streckenmodelle.ps1 - Streckenmodell
Definiert das Datenobjekt für einen einzelnen Streckenabschnitt.

Diese Implementierungsdatei wird von Strecke.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# New-Stage: Erstellt ein einzelnes Strecken-Objekt mit Station/Verspätung/Belegung/Baustelle.
function New-Stage([string]$Name, [bool]$Station, [int]$Delay, [int]$Occupancy, [bool]$Construction) {
    [pscustomobject]@{
        Name = $Name
        Station = $Station
        Delay = $Delay
        Occupancy = $Occupancy
        Construction = $Construction
    }
}
