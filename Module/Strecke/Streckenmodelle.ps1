# Streckenmodelle: internes Kapitel von Strecke.psm1 (nicht direkt starten).

# New-Stage: Erstellt ein einzelnes Strecken-Objekt mit Station/Verspätung/Belegung/Baustelle.
function New-Stage([string]$Name, [bool]$Station, [int]$Delay, [int]$Occupancy, [bool]$Construction) {
    [pscustomobject]@{ Name = $Name; Station = $Station; Delay = $Delay; Occupancy = $Occupancy; Construction = $Construction }
}

