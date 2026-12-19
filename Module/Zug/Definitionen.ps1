#requires -Version 7.6
<#
Definitionen.ps1 - Zugriff auf die statischen Tabellen im Ordner Daten.

Die drei Tabellen werden einmal beim Import von Zug.psm1 geladen.
Diese Funktionen geben die Definitionen zurueck; sie veraendern keine Spielstaende.
#>

# Gibt eine Wagenvorlage zurueck oder $null bei unbekanntem Wagentyp.
function Get-WagonDefinition([string]$Kind) {
    return $script:WagonTypes[$Kind]
}

# Alte Schueler-/VIP-Itemdefinitionen bleiben für bestehende Tests/Saves lesbar.
# Im neuen Shop sind sie nicht mehr kaufbar.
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


# Get-WagonLabel: Erstellt die sichtbare Bezeichnung aus der Wagentyp-Tabelle.
# Das Zug-Modul kann damit seine eigenen Meldungen schreiben, ohne das
# Anzeige-Modul zurueck importieren zu muessen (keine zirkulaere Abhaengigkeit).
function Get-WagonLabel($Wagon) {
    $definition = Get-WagonDefinition ([string]$Wagon.Kind)
    if ($null -ne $definition) {
        $name = [string]$definition.Name
    }
    else {
        $name = [string]$Wagon.Kind
    }
    if ([int]$Wagon.Decks -gt 1) {
        $name += (Get-GameText 'Definitionen.DoppelstockZusatz')
    }
    return $name
}
