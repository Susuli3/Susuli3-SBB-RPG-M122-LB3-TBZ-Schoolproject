#requires -Version 5.1
<#
Werte.ps1 - Züge, Wagen, Passagiere und ihre Werte.
Diese Datei wird nur von Zug.psm1 geladen. Nicht direkt starten.
#>

# Random-Number: Zufallszahl zwischen Min und Max, beide Grenzen eingeschlossen.
function Random-Number([int]$Min, [int]$Max) { Get-Random -Minimum $Min -Maximum ($Max + 1) }


# Limit: Klemmt einen Zahlenwert auf ein Minimum und Maximum (z.B. HP).
function Limit([int]$Value, [int]$Min, [int]$Max) { [Math]::Min($Max, [Math]::Max($Min, $Value)) }


# Get-Stats: Berechnet aus AKTIVEN Wagen aktuelle MaxHP, Angriff und Passagierzahl; entgleiste Wagen zählen nicht.
function Get-Stats($Train) {
    [double]$hp = 0
    [double]$damage = 0
    [int]$passengerCount = 0
    [int]$capacity = 0
    [int]$excess = 0
    foreach ($w in @($Train.Wagons)) {
        # Entgleiste Wagen zählen für keine Eigenschaft mehr.
        if ($w.Derailed) { continue } # ALL wagon effects disappear when derailed.
        $p = [int]$w.Passengers
        $passengerCount += $p
        $capacity += [int]$w.Capacity
        if ($p -gt [int]$w.Capacity) { $excess += ($p - [int]$w.Capacity) }
        switch ($w.Kind) {
            'Second' { $hp += $p * 2.0; $damage += $p * 0.35 }
            'First' { $hp += $p * 1.3; $damage += $p * 1.05 }
            'Restaurant' { } # Restaurant is support, not an attack wagon.
        }
    }
    # Überfüllung: der Zug erhält einen 25%-Angriffsmalus.
    if ($excess -gt 0) { $damage *= 0.75 }
    if ([int]$Train.FineTurns -gt 0) { $damage *= 0.85 }
    [pscustomobject]@{
        MaxHP = [Math]::Max(1, [int][Math]::Ceiling($hp))
        Attack = [Math]::Max(1, [int][Math]::Floor($damage))
        Passengers = $passengerCount; Capacity = $capacity; Overcrowded = $excess
        ActiveWagons = @($Train.Wagons | Where-Object { -not $_.Derailed }).Count
    }
}


# Clamp-HP: Stellt sicher, dass HP nie kleiner als 0 oder grösser als MaxHP sind.
function Clamp-HP($Train) {
    $maximum = (Get-Stats $Train).MaxHP
    $Train.HP = Limit ([int]$Train.HP) 0 $maximum
}

