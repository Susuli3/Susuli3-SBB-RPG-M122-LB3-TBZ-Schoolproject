#requires -Version 5.1
<#
Billetkontrolle.ps1 - Billetkontrolle
Berechnet Chancen und Folgen der Kontrolle von Passagieren.

Diese Implementierungsdatei wird von Regeln.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Inspector-Check: Chance-basierte Billetkontrolle mit kleinen Bussen, Malus oder Fahrgastentfernung.
function Inspector-Check($Source, $Target) {
    if (-not $Source.Inspector) { return 'Kein Kontrolleur im Personal-Slot.' }
    if ($Source.InspectorCooldown -gt 0) {
        return 'Kontrolleur ist noch nicht wieder bereit (Abklingzeit).'
    }
    $Source.InspectorCooldown = 3
    # Ungültige Tickets sind pro Wagen simuliert (keine echten API-Personendaten).
    $invalid = 0
    foreach ($wagon in @($Target.Wagons)) {
        if (-not $wagon.Derailed) { $invalid += [int]$wagon.InvalidTickets }
    }
    if ($invalid -le 0) {
        return 'Billetkontrolle: Alle Tickets gültig / keine Verstösse.'
    }
    $passengerCount = [Math]::Max(1, (Get-Stats $Target).Passengers)
    # Grössere Quote ungültiger Tickets = höhere Erfolgswahrscheinlichkeit.
    # Compliance-Upgrade des ZIELS senkt diese Chance.
    $chance = Limit (40 + [int][Math]::Floor(100.0 * $invalid / $passengerCount) - ([int]$Target.InspectorUpgrade * 12)) 10 85
    if ((Random-Number 1 100) -gt $chance) {
        return 'Billetkontrolle: Keine Verstösse entdeckt.'
    }
    $roll = Random-Number 1 100
    if ($roll -le 45) {
        $fine = Random-Number 5 12
        $Target.Money = [Math]::Max(0, [int]$Target.Money - $fine)
        $Target.FineTurns = 2
        return ('Billetkontrolle: CHF ' + $fine + ' Busse und 2 Züge -15% Angriff.')
    }
    elseif ($roll -le 85) {
        $removedPassengers = Eject-Passengers $Target ([Math]::Min($invalid, (Random-Number 3 7)))
        return ('Billetkontrolle: ' + $removedPassengers + ' Personen hinausgeworfen. HP UND Schaden können sinken.')
    }
    else {
        $removedPassengers = Eject-Passengers $Target ([Math]::Min($invalid, (Random-Number 2 4)))
        $fine = Random-Number 4 9
        $Target.Money = [Math]::Max(0, [int]$Target.Money - $fine)
        return ('Billetkontrolle: ' + $removedPassengers + ' Personen entfernt und CHF ' + $fine + ' Busse.')
    }
}
