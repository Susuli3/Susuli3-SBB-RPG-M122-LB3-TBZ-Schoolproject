#requires -Version 5.1
<#
Passagiere.ps1 - Passagierverwaltung
Steuert Ein- und Ausstieg sowie verbrauchbare Personengruppen.

Diese Implementierungsdatei wird von Zug.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Eject-Passengers: Wirft zuerst Personen ohne gültige Tickets hinaus, danach ggf. weitere; reduziert HP und Schaden.
function Eject-Passengers($Train, [int]$Count) {
    # Nach dem Auswurf sinken HP UND Angriff; normale Treffer ändern nur HP.
    $remaining = $Count
    $wagons = @($Train.Wagons | Where-Object { -not $_.Derailed -and $_.Passengers -gt 0 })
    # 1) Verstösse zuerst: Passagiere ohne gültige Tickets verlassen den Zug.
    foreach ($wagon in @($wagons | Sort-Object InvalidTickets -Descending)) {
        if ($remaining -le 0) { break }
        $removedPassengers = [Math]::Min($remaining, [int]$wagon.InvalidTickets)
        $oldMaximum = Get-WagonMaximumHP $wagon
        $wagon.Passengers = [int]$wagon.Passengers - $removedPassengers
        $wagon.InvalidTickets = [int]$wagon.InvalidTickets - $removedPassengers
        Update-WagonPassengerHealth $Train $wagon $oldMaximum
        $remaining -= $removedPassengers
    }
    # 2) Falls nötig weitere Fahrgäste entfernen; HP und MaxHP sinken.
    foreach ($wagon in @($wagons | Sort-Object Passengers -Descending)) {
        if ($remaining -le 0) { break }
        $removedPassengers = [Math]::Min($remaining, [int]$wagon.Passengers)
        $oldMaximum = Get-WagonMaximumHP $wagon
        $wagon.Passengers = [int]$wagon.Passengers - $removedPassengers
        Update-WagonPassengerHealth $Train $wagon $oldMaximum
        $remaining -= $removedPassengers
    }
    $totalRemoved = $Count - $remaining
    Clamp-HP $Train
    return $totalRemoved
}


# Add-Passengers: Lässt neue Personen einsteigen und erhöht die HP; Überfüllung bis 125% kann erlaubt sein.
function Add-Passengers($Train, [int]$Count, [bool]$AllowOvercrowding = $true) {
    $remaining = $Count
    foreach ($wagon in @($Train.Wagons | Where-Object { -not $_.Derailed -and $_.Capacity -gt 0 })) {
        if ($remaining -le 0) { break }
        $maxPassengers = [int]$wagon.Capacity
        if ($AllowOvercrowding) { $maxPassengers = [int][Math]::Ceiling($maxPassengers * 1.25) }
        $space = [Math]::Max(0, $maxPassengers - [int]$wagon.Passengers)
        $addedPassengers = [Math]::Min($space, $remaining)
        $oldMaximum = Get-WagonMaximumHP $wagon
        $wagon.Passengers = [int]$wagon.Passengers + $addedPassengers
        $wagon.InvalidTickets = [int]$wagon.InvalidTickets + [int][Math]::Floor($addedPassengers * (Random-Number 5 20) / 100.0)
        Update-WagonPassengerHealth $Train $wagon $oldMaximum
        $remaining -= $addedPassengers
    }
    Clamp-HP $Train
    return ($Count - $remaining)
}


# Invoke-PassengerItemAction: Fuehrt die Aktion aus und gibt ein klares Ergebnis zurueck.
# Die Spiellogik muss die angezeigte Meldung nicht mehr nach Textmustern pruefen.
# Erfolg und Verbrauch eines Kampfzuges sind damit unabhaengig von Uebersetzungen.
function Invoke-PassengerItemAction($Train, [string]$Type) {
    $outcome = [pscustomobject]@{
        Success      = $false
        ConsumesTurn = $false
        Message      = ''
    }

    $itemDefinition = Get-PassengerItemDefinition $Type
    if ($null -eq $itemDefinition) {
        $outcome.Message = 'Unbekannter Personentyp.'
        return $outcome
    }

    $kind = [string]$itemDefinition.WagonKind
    $amount = [int]$itemDefinition.Passengers
    $inventoryProperty = [string]$itemDefinition.InventoryProperty

    if ([int]$Train.$inventoryProperty -le 0) {
        $outcome.Message = 'Keine solche Personengruppe im Inventar.'
        return $outcome
    }

    foreach ($wagon in @($Train.Wagons)) {
        if ($wagon.Kind -ne $kind -or $wagon.Derailed) {
            continue
        }

        $maximum = [int][Math]::Ceiling($wagon.Capacity * 1.25)
        $freeSpace = [Math]::Max(0, $maximum - [int]$wagon.Passengers)
        $addedPassengers = [Math]::Min($amount, $freeSpace)
        if ($addedPassengers -le 0) {
            continue
        }

        $oldMaximum = Get-WagonMaximumHP $wagon
        $wagon.Passengers = [int]$wagon.Passengers + $addedPassengers
        $Train.$inventoryProperty = [int]$Train.$inventoryProperty - 1
        Update-WagonPassengerHealth $Train $wagon $oldMaximum
        Clamp-HP $Train

        $outcome.Success = $true
        $outcome.ConsumesTurn = $true
        $outcome.Message = ('Personen-Item: +' + $addedPassengers + ' Passagiere in ' + (Get-WagonLabel $wagon))
        return $outcome
    }

    $outcome.Message = 'Kein geeigneter aktiver Wagen mit Platz.'
    return $outcome
}


# Use-PassengerItem: Bestehende Text-Schnittstelle bleibt kompatibel.
# Andere Module und die alten Tests koennen weiterhin eine Zeichenkette erwarten.
function Use-PassengerItem($Train, [string]$Type) {
    $outcome = Invoke-PassengerItemAction $Train $Type
    return [string]$outcome.Message
}
