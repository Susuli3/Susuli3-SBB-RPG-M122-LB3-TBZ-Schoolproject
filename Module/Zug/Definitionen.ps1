#requires -Version 5.1
<#
Definitionen.ps1 - Zugriff auf die statischen Tabellen im Ordner Daten.

Die drei Tabellen werden einmal beim Import von Zug.psm1 geladen.
Diese Funktionen geben die Definitionen zurueck; sie veraendern keine Spielstaende.
#>

# Gibt eine Wagenvorlage zurueck oder $null bei unbekanntem Wagentyp.
function Get-WagonDefinition([string]$Kind) {
    return $script:WagonTypes[$Kind]
}

# Liest die Vorlage fuer eine Schueler- oder VIP-Gruppe.
function Get-PassengerItemDefinition([string]$Code) {
    return $script:PassengerGroups[$Code]
}

# Intern: Bewahrt die bisherige Fallback-Regel fuer nicht-Second-Wagen.
# Die Werte selbst stehen nur noch in Wagentypen.psd1.
function Get-PassengerHPValue([string]$Kind) {
    if ($Kind -eq 'Second') {
        return [double]$script:WagonTypes.Second.HitPointsPerPassenger
    }
    return [double]$script:WagonTypes.First.HitPointsPerPassenger
}
