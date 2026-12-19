#requires -Version 5.1
<#
Wagenfaehigkeiten (kein Kauf-Item):
VIP: 20% der Passagiere der 1. Klasse wechseln in die 2. Klasse;
     zwei spaetere Angriffe erhalten +30% auf den Anteil der 2. Klasse.
Klassenchaos: 15% der Passagiere 2. Klasse verlieren dauerhaft ihr Billet;
             zwei gegnerische Angriffe verlieren 30% ihres 1.-Klasse-Anteils.
Beide benoetigen aktive Wagen, Mindestbelegung, eine Aktion und Cooldown.
#>
function New-AbilityResult([bool]$Success, [string]$Message) {
    return [pscustomobject]@{ Success = $Success; ConsumesTurn = $Success; Message = $Message }
}

function Invoke-WagonAbility($Actor, $Opponent, [string]$Ability) {
    switch ($Ability) {
        'V' {
            if ([int]$Actor.VIPAbilityCooldown -gt 0) { return (New-AbilityResult $false 'VIP-Fähigkeit noch in Abklingzeit.') }
            $first = @($Actor.Wagons | Where-Object { -not $_.Derailed -and $_.Kind -eq 'First' })
            $passengers = 0
            foreach ($wagon in $first) { $passengers += [int]$wagon.Passengers }
            if ($passengers -lt 4) { return (New-AbilityResult $false 'VIP-Sponsoring benötigt mindestens 4 Passagiere der 1. Klasse.') }
            $payment = [Math]::Max(1, [int][Math]::Ceiling($passengers * 0.20))
            $free = 0
            foreach ($wagon in @($Actor.Wagons | Where-Object { -not $_.Derailed -and $_.Kind -eq 'Second' })) {
                $free += [Math]::Max(0, [int]$wagon.Capacity - [int]$wagon.Passengers)
            }
            if ($free -lt $payment) { return (New-AbilityResult $false 'Zu wenig freie Plätze in der 2. Klasse für den VIP-Wechsel.') }
            $moved = Move-VIPPassengers $Actor $payment
            if ($moved -ne $payment) { throw 'VIP-Transfer nicht vollständig. Die Aktion wurde abgebrochen.' }
            $Actor.VIPBoostAttacks = 2
            $Actor.VIPAbilityCooldown = 3
            return (New-AbilityResult $true ('VIP-Sponsoring: {0} Personen umklassiert. +30% Angriff der 2. Klasse für 2 Angriffe.' -f $moved))
        }
        'S' {
            if ([int]$Actor.ChaosAbilityCooldown -gt 0) { return (New-AbilityResult $false 'Klassenchaos noch in Abklingzeit.') }
            $targetFirst = @($Opponent.Wagons | Where-Object { -not $_.Derailed -and $_.Kind -eq 'First' -and $_.Passengers -gt 0 })
            if ($targetFirst.Count -lt 1) { return (New-AbilityResult $false 'Gegner besitzt keinen aktiven 1.-Klasse-Wagen.') }
            $second = @($Actor.Wagons | Where-Object { -not $_.Derailed -and $_.Kind -eq 'Second' })
            $passengers = 0
            foreach ($wagon in $second) { $passengers += [int]$wagon.Passengers }
            if ($passengers -lt 6) { return (New-AbilityResult $false 'Klassenchaos benötigt mindestens 6 Passagiere der 2. Klasse.') }
            $payment = [Math]::Max(1, [int][Math]::Ceiling($passengers * 0.15))
            $madeIllegal = Invalidate-ClassTickets $Actor 'Second' $payment
            if ($madeIllegal -ne $payment) { return (New-AbilityResult $false 'Zu wenige Fahrgäste mit gültigen Tickets.') }
            $Opponent.FirstClassDisruptionAttacks = 2
            $Actor.ChaosAbilityCooldown = 3
            return (New-AbilityResult $true ('Klassenchaos: {0} Tickets ungültig. Gegnerischer 1.-Klasse-Angriff 2 Angriffe lang -30%.' -f $madeIllegal))
        }
        default { return (New-AbilityResult $false 'Unbekannte Wagenfähigkeit.') }
    }
}
