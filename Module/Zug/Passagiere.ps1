#requires -Version 7.6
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
        $wagon.PersistentInvalidTickets = [Math]::Max(0, [int]$wagon.PersistentInvalidTickets - $removedPassengers)
        Update-WagonPassengerHealth $Train $wagon $oldMaximum
        $remaining -= $removedPassengers
    }
    # 2) Falls nötig weitere Fahrgäste entfernen; HP und MaxHP sinken.
    foreach ($wagon in @($wagons | Sort-Object Passengers -Descending)) {
        if ($remaining -le 0) { break }
        $removedPassengers = [Math]::Min($remaining, [int]$wagon.Passengers)
        $oldMaximum = Get-WagonMaximumHP $wagon
        $wagon.Passengers = [int]$wagon.Passengers - $removedPassengers
        $wagon.InvalidTickets = [Math]::Min([int]$wagon.InvalidTickets, [int]$wagon.Passengers)
        $wagon.PersistentInvalidTickets = [Math]::Min([int]$wagon.PersistentInvalidTickets, [int]$wagon.Passengers)
        Update-WagonPassengerHealth $Train $wagon $oldMaximum
        $remaining -= $removedPassengers
    }
    $totalRemoved = $Count - $remaining
    Limit-TrainHealth $Train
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
        $wagon.InvalidTickets = [int]$wagon.InvalidTickets + [int][Math]::Floor($addedPassengers * (Get-GameRandomNumber 5 20) / 100.0)
        Update-WagonPassengerHealth $Train $wagon $oldMaximum
        $remaining -= $addedPassengers
    }
    Limit-TrainHealth $Train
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
        $outcome.Message = (Get-GameText 'Passagiere.UnbekannterPersonentyp')
        return $outcome
    }

    $kind = [string]$itemDefinition.WagonKind
    $amount = [int]$itemDefinition.Passengers
    $inventoryProperty = [string]$itemDefinition.InventoryProperty

    if ([int]$Train.$inventoryProperty -le 0) {
        $outcome.Message = (Get-GameText 'Passagiere.KeineSolchePersonengruppeImInventar')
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
        Limit-TrainHealth $Train

        $outcome.Success = $true
        $outcome.ConsumesTurn = $true
        $outcome.Message = ((Get-GameText 'Passagiere.PersonenItem') + $addedPassengers + (Get-GameText 'Passagiere.PassagiereIn') + (Get-WagonLabel $wagon))
        return $outcome
    }

    $outcome.Message = (Get-GameText 'Passagiere.KeinGeeigneterAktiverWagenMitPlatz')
    return $outcome
}


# Use-PassengerItem: Bestehende Text-Schnittstelle bleibt kompatibel.
# Andere Module und die alten Tests koennen weiterhin eine Zeichenkette erwarten.
function Use-PassengerItem($Train, [string]$Type) {
    $outcome = Invoke-PassengerItemAction $Train $Type
    return [string]$outcome.Message
}


# Schwarzfahreranteil wird zu Beginn jeder Runde neu bestimmt.
# Durch Klassenchaos dauerhaft ungueltige Tickets bleiben zusaetzlich bestehen.
# Ein Passagier darf nicht doppelt als Schwarzfahrer gezaehlt werden.
function Shuffle-InvalidTickets($Train, [int]$Percent = -1) {
    if ($Percent -lt 0) { $Percent = Get-GameRandomNumber 5 20 }
    foreach ($wagon in @($Train.Wagons)) {
        if ($wagon.Derailed -or [int]$wagon.Passengers -le 0) {
            $wagon.InvalidTickets = 0
            continue
        }
        $persistent = [Math]::Min([int]$wagon.Passengers, [Math]::Max(0, [int]$wagon.PersistentInvalidTickets))
        $wagon.PersistentInvalidTickets = $persistent
        $randomCount = [int][Math]::Floor(([int]$wagon.Passengers - $persistent) * $Percent / 100.0)
        $wagon.InvalidTickets = $persistent + $randomCount
    }
}

# VIP-Opfer: 1.-Klasse-Fahrgaeste wechseln physisch in die 2. Klasse.
# Die erste Klasse verliert entsprechend HP und Angriff; die zweite gewinnt.
function Move-VIPPassengers($Train, [int]$RequestedCount) {
    $firstWagons = @($Train.Wagons | Where-Object { $_.Kind -eq 'First' -and -not $_.Derailed })
    $secondWagons = @($Train.Wagons | Where-Object { $_.Kind -eq 'Second' -and -not $_.Derailed })
    $available = 0
    foreach ($wagon in $secondWagons) { $available += [Math]::Max(0, [int]$wagon.Capacity - [int]$wagon.Passengers) }
    if ($RequestedCount -le 0 -or $available -lt $RequestedCount) { return 0 }
    $remaining = $RequestedCount
    foreach ($source in $firstWagons) {
        if ($remaining -le 0) { break }
        $amount = [Math]::Min([int]$source.Passengers, $remaining)
        if ($amount -le 0) { continue }
        $previousMaximum = Get-WagonMaximumHP $source
        $source.Passengers = [int]$source.Passengers - $amount
        # Die zu versetzenden Passagiere werden vorrangig unter den
        # legalen gewaehlt: Illegale bleiben eine Kontrolle-Risikoquelle.
        $source.InvalidTickets = [Math]::Min([int]$source.Passengers, [int]$source.InvalidTickets)
        $source.PersistentInvalidTickets = [Math]::Min([int]$source.Passengers, [int]$source.PersistentInvalidTickets)
        Update-WagonPassengerHealth $Train $source $previousMaximum
        $toTransfer = $amount
        foreach ($target in $secondWagons) {
            if ($toTransfer -le 0) { break }
            $free = [Math]::Max(0, [int]$target.Capacity - [int]$target.Passengers)
            $added = [Math]::Min($free, $toTransfer)
            if ($added -le 0) { continue }
            $targetMaximum = Get-WagonMaximumHP $target
            $target.Passengers = [int]$target.Passengers + $added
            Update-WagonPassengerHealth $Train $target $targetMaximum
            $toTransfer -= $added
        }
        $remaining -= $amount
    }
    [void](Sync-TrainHealth $Train)
    return $RequestedCount - $remaining
}

# Es koennen nur aktuell gueltige Tickets ungueltig werden.
function Invalidate-ClassTickets($Train, [string]$Kind, [int]$RequestedCount) {
    $available = 0
    $wagons = @($Train.Wagons | Where-Object { $_.Kind -eq $Kind -and -not $_.Derailed })
    foreach ($wagon in $wagons) {
        $available += [Math]::Max(0, [int]$wagon.Passengers - [int]$wagon.InvalidTickets)
    }
    if ($RequestedCount -le 0 -or $available -lt $RequestedCount) { return 0 }
    $remaining = $RequestedCount
    foreach ($wagon in $wagons) {
        if ($remaining -le 0) { break }
        $valid = [Math]::Max(0, [int]$wagon.Passengers - [int]$wagon.InvalidTickets)
        $count = [Math]::Min($valid, $remaining)
        $wagon.InvalidTickets = [int]$wagon.InvalidTickets + $count
        $wagon.PersistentInvalidTickets = [int]$wagon.PersistentInvalidTickets + $count
        $remaining -= $count
    }
    return $RequestedCount - $remaining
}
