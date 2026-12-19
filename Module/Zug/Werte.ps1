#requires -Version 5.1
<#
Werte.ps1 - Berechnete Zugwerte
Berechnet HP, Angriff, Überfüllung und Ressourcen-Grenzen.

Diese Implementierungsdatei wird von Zug.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Random-Number: Zufallszahl zwischen Min und Max, beide Grenzen eingeschlossen.
function Random-Number([int]$Min, [int]$Max) {
    Get-Random -Minimum $Min -Maximum ($Max + 1)
}


# Limit: Klemmt einen Zahlenwert auf ein Minimum und Maximum (z.B. HP).
function Limit([int]$Value, [int]$Min, [int]$Max) {
    [Math]::Min($Max, [Math]::Max($Min, $Value))
}


# Get-Stats: Berechnet die aktuellen Zugwerte aus aktiven Wagen.
# Ein normaler HP-Treffer ändert NICHT die Passagierzahl und damit auch NICHT
# den Angriff. Personenentfernung und Entgleisung können dagegen HP/ATK senken.
# Restaurantwagen liefern keine eigenen Angriffswerte.
function Get-Stats($Train) {
    [double]$hitPoints = 0
    [double]$attackPower = 0
    [int]$passengerCount = 0
    [int]$capacity = 0
    [int]$extraPassengers = 0
    foreach ($wagon in @($Train.Wagons)) {
        # Entgleiste Wagen zählen für keine Eigenschaft mehr.
        if ($wagon.Derailed) { continue } # ALL wagon effects disappear when derailed.
        $passengers = [int]$wagon.Passengers
        $passengerCount += $passengers
        $capacity += [int]$wagon.Capacity
        if ($passengers -gt [int]$wagon.Capacity) { $extraPassengers += ($passengers - [int]$wagon.Capacity) }
        switch ($wagon.Kind) {
            'Second' {
                $wagonDefinition = Get-WagonDefinition 'Second'
                $hitPoints += $passengers * [double]$wagonDefinition.HitPointsPerPassenger
                $attackPower += $passengers * [double]$wagonDefinition.AttackPerPassenger
            }
            'First' {
                $wagonDefinition = Get-WagonDefinition 'First'
                $hitPoints += $passengers * [double]$wagonDefinition.HitPointsPerPassenger
                $attackPower += $passengers * [double]$wagonDefinition.AttackPerPassenger
            }
            'Restaurant' { } # Restaurant bleibt ein reiner Supportwagen.
        }
    }
    # Überfüllung: der Zug erhält einen 25%-Angriffsmalus.
    if ($extraPassengers -gt 0) { $attackPower *= 0.75 }
    if ([int]$Train.FineTurns -gt 0) { $attackPower *= 0.85 }
    [pscustomobject]@{
        MaxHP = [Math]::Max(1, [int][Math]::Ceiling($hitPoints))
        Attack = [Math]::Max(1, [int][Math]::Floor($attackPower))
        Passengers = $passengerCount
        Capacity = $capacity
        Overcrowded = $extraPassengers
        ActiveWagons = @($Train.Wagons | Where-Object { -not $_.Derailed }).Count
    }
}


# Clamp-HP: Stellt sicher, dass HP nie kleiner als 0 oder grösser als MaxHP sind.
function Clamp-HP($Train) {
    $maximum = (Get-Stats $Train).MaxHP
    $Train.HP = Limit ([int]$Train.HP) 0 $maximum
}
