#requires -Version 7.6
<#
Gesundheit.ps1 - Segmentierte Wagen-HP (v0.7)

Ein Wagen hat seine eigenen HP. Der Zugwert HP ist die Summe der HP
aller aktiven Wagen und wird nach jeder Aenderung neu berechnet.

Regeln:
- Treffer treffen zuerst den vordersten noch aktiven Wagen.
- Ein Wagen mit 0 HP entgleist und verliert seine passiven Effekte.
- Normale Treffer entfernen KEINE Passagiere; ATK bleibt bis zur
  Entgleisung gleich. Fahrgastverlust ist eine separate Mechanik.
- Im Kampf kann nur der Bahnhof-Joker einen Wagen wieder anhaengen.
#>

# Das Maximum wird aus den aktuellen Eigenschaften berechnet, nicht aus dem möglicherweise beschädigten Istwert.
function Get-WagonMaximumHP($Wagon) {
    $definition = Get-WagonDefinition ([string]$Wagon.Kind)
    if ($null -eq $definition) { return 0 }

    if ($Wagon.Kind -eq 'Restaurant') {
        # Der Supportwagen besitzt keine Passagiere, braucht aber eigene HP.
        return [int]$definition.StructuralHitPoints
    }

    # Ein leerer Personenwagen besitzt noch mindestens 1 strukturellen HP.
    # So kann er am Bahnhof auch ohne Passagiere wieder angehaengt werden.
    return [Math]::Max(1, [int][Math]::Ceiling(
        [int]$Wagon.Passengers * [double]$definition.HitPointsPerPassenger
    ))
}

function Initialize-WagonHealth($Wagon) {
    $maximum = Get-WagonMaximumHP $Wagon
    if ($null -eq $Wagon.PSObject.Properties['HP']) {
        $Wagon | Add-Member -NotePropertyName HP -NotePropertyValue $maximum
    }
    $Wagon.HP = Limit-GameValue ([int]$Wagon.HP) 0 $maximum
    if ($Wagon.Derailed) { $Wagon.HP = 0 }
}

# Die segmentierten Wagen-HP sind die Grundlage des Gesamtwertes; gemeinsam synchronisieren vermeidet widersprüchliche Anzeigen.
function Sync-TrainHealth($Train) {
    $total = 0
    foreach ($wagon in @($Train.Wagons)) {
        Initialize-WagonHealth $wagon
        if (-not $wagon.Derailed) {
            $total += [int]$wagon.HP
        }
    }
    $Train.HP = $total
    return $total
}

function Set-TrainHealth($Train, [int]$Value) {
    # Fuer Altspielstaende und explizite Tests: ein Gesamtwert wird auf
    # die Wagen verteilt. Die Methode bleibt deterministisch.
    $maximum = (Get-Stats $Train).MaxHP
    $target = Limit-GameValue $Value 0 $maximum
    $remaining = $target
    $wagons = @($Train.Wagons | Where-Object { -not $_.Derailed })

    # Proportionale Verteilung, damit alte Saves nicht unnoetig einen
    # einzelnen Wagen verlieren, nur weil frueher globale HP verwendet wurden.
    $totalMaximum = 0
    foreach ($wagon in $wagons) { $totalMaximum += Get-WagonMaximumHP $wagon }

    foreach ($wagon in $wagons) {
        $wagonMax = Get-WagonMaximumHP $wagon
        $share = if ($totalMaximum -gt 0) {
            [int][Math]::Floor($target * $wagonMax / [double]$totalMaximum)
        }
        else { 0 }
        $wagon.HP = [Math]::Min($wagonMax, $share)
        $remaining -= [int]$wagon.HP
    }

    # Rundungsreste verteilen, ohne MaxHP eines Wagens zu ueberschreiten.
    foreach ($wagon in $wagons) {
        if ($remaining -le 0) { break }
        $free = (Get-WagonMaximumHP $wagon) - [int]$wagon.HP
        $addition = [Math]::Min($free, $remaining)
        $wagon.HP = [int]$wagon.HP + $addition
        $remaining -= $addition
    }

    foreach ($wagon in $wagons) {
        if ([int]$wagon.HP -le 0) {
            $wagon.Derailed = $true
            $wagon.RepairProgress = 0
        }
    }
    [void](Sync-TrainHealth $Train)
}

function Add-WagonDamage($Train, [int]$Amount, [int]$TargetIndex = -1) {
    # Bei einem normalen Angriff (-1) wird von vorne nach hinten verteilt.
    # Eine Spezialaktion kann explizit einen Wagen treffen.
    $remaining = [Math]::Max(0, $Amount)
    $applied = 0
    $start = if ($TargetIndex -ge 0) { $TargetIndex } else { 0 }

    for ($wagonIndex = $start; $wagonIndex -lt @($Train.Wagons).Count; $wagonIndex++) {
        if ($remaining -le 0) { break }
        $wagon = $Train.Wagons[$wagonIndex]
        if ($wagon.Derailed -or [int]$wagon.HP -le 0) { continue }

        $taken = [Math]::Min($remaining, [int]$wagon.HP)
        $wagon.HP = [int]$wagon.HP - $taken
        $applied += $taken
        $remaining -= $taken

        if ([int]$wagon.HP -eq 0) {
            $wagon.Derailed = $true
            $wagon.RepairProgress = 0
        }
        # Ein gezielter Angriff trifft nur den gewaehlten Wagen.
        if ($TargetIndex -ge 0) { break }
    }

    [void](Sync-TrainHealth $Train)
    return $applied
}

function Add-WagonHealing($Train, [int]$Amount) {
    $remaining = [Math]::Max(0, $Amount)
    $healed = 0
    foreach ($wagon in @($Train.Wagons)) {
        if ($remaining -le 0) { break }
        if ($wagon.Derailed) { continue }
        $maximum = Get-WagonMaximumHP $wagon
        $missing = [Math]::Max(0, $maximum - [int]$wagon.HP)
        $addition = [Math]::Min($missing, $remaining)
        $wagon.HP = [int]$wagon.HP + $addition
        $remaining -= $addition
        $healed += $addition
    }
    [void](Sync-TrainHealth $Train)
    return $healed
}

function Update-WagonPassengerHealth($Train, $Wagon, [int]$OldMaximum) {
    # Fahrgaeste veraendern die maximalen HP des betreffenden Wagens.
    # Ein normales Schadensereignis ruft diese Funktion niemals auf.
    $newMaximum = Get-WagonMaximumHP $Wagon
    $difference = $newMaximum - $OldMaximum
    $Wagon.HP = Limit-GameValue ([int]$Wagon.HP + $difference) 0 $newMaximum
    if (-not $Wagon.Derailed -and $Wagon.HP -le 0) {
        $Wagon.Derailed = $true
        $Wagon.RepairProgress = 0
    }
    [void](Sync-TrainHealth $Train)
}
