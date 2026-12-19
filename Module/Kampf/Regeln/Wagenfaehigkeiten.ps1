#requires -Version 7.6
<#
Wagenfaehigkeiten (kein Kauf-Item):
VIP: 20% der Passagiere der 1. Klasse wechseln in die 2. Klasse;
     drei spaetere Angriffe erhalten +100% auf den Anteil der 2. Klasse.
Klassenchaos: bis zu 15% der aktuell sichtbaren Passagiere 2. Klasse erhalten ungültige Billette (konkrete Zahl zufällig); permanente Billette bleiben bestehen;
             drei gegnerische Angriffe verlieren 55% ihres 1.-Klasse-Anteils.
Beide benoetigen aktive Wagen, Mindestbelegung, eine Aktion und Cooldown.
#>
# Die einheitliche Struktur trennt eine tatsächlich ausgeführte Fähigkeit von einem abgelehnten Versuch.
function New-AbilityResult([bool]$Success, [string]$Message) {
    return [pscustomobject]@{ Success = $Success; ConsumesTurn = $Success; Message = $Message }
}

function Invoke-WagonAbility($Actor, $Opponent, [string]$Ability) {
    switch ($Ability) {
        'V' {
            if ([int]$Actor.VIPAbilityCooldown -gt 0) { return (New-AbilityResult $false (Get-GameText 'Wagenfaehigkeiten.VipFahigkeitNochInAbklingzeit')) }
            $first = @($Actor.Wagons | Where-Object { -not $_.Derailed -and $_.Kind -eq 'First' })
            $passengers = 0
            foreach ($wagon in $first) { $passengers += [int]$wagon.Passengers }
            if ($passengers -lt 4) { return (New-AbilityResult $false (Get-GameText 'Wagenfaehigkeiten.VipSponsoringBenotigtMindestens4PassagiereDer')) }
            $payment = [Math]::Max(1, [int][Math]::Ceiling($passengers * 0.20))
            $free = 0
            foreach ($wagon in @($Actor.Wagons | Where-Object { -not $_.Derailed -and $_.Kind -eq 'Second' })) {
                $free += [Math]::Max(0, [int]$wagon.Capacity - [int]$wagon.Passengers)
            }
            if ($free -lt $payment) { return (New-AbilityResult $false (Get-GameText 'Wagenfaehigkeiten.ZuWenigFreiePlatzeInDer2')) }
            $moved = Move-VIPPassengers $Actor $payment
            if ($moved -ne $payment) { throw (Get-GameText 'Wagenfaehigkeiten.VipTransferNichtVollstandigDieAktionWurde') }
            $Actor.VIPBoostAttacks = 3
            $Actor.VIPAbilityCooldown = 4
            return (New-AbilityResult $true ((Get-GameText 'Wagenfaehigkeiten.VipSponsoring0PersonenUmklassiert30Angriff') -f $moved))
        }
        'S' {
            if ([int]$Actor.ChaosAbilityCooldown -gt 0) { return (New-AbilityResult $false (Get-GameText 'Wagenfaehigkeiten.KlassenchaosNochInAbklingzeit')) }
            $targetFirst = @($Opponent.Wagons | Where-Object { -not $_.Derailed -and $_.Kind -eq 'First' -and $_.Passengers -gt 0 })
            if ($targetFirst.Count -lt 1) { return (New-AbilityResult $false (Get-GameText 'Wagenfaehigkeiten.GegnerBesitztKeinenAktiven1KlasseWagen')) }
            $second = @($Actor.Wagons | Where-Object { -not $_.Derailed -and $_.Kind -eq 'Second' })
            $passengers = 0
            foreach ($wagon in $second) { $passengers += [int]$wagon.Passengers }
            if ($passengers -lt 6) { return (New-AbilityResult $false (Get-GameText 'Wagenfaehigkeiten.KlassenchaosBenotigtMindestens6PassagiereDer2')) }
            $payment = [Math]::Max(1, [int][Math]::Ceiling($passengers * 0.15))
            $madeIllegal = Invalidate-ClassTickets $Actor 'Second' $payment
            if ($madeIllegal -ne $payment) { return (New-AbilityResult $false (Get-GameText 'Wagenfaehigkeiten.ZuWenigeFahrgasteMitGultigenTickets')) }
            $Opponent.FirstClassDisruptionAttacks = 3
            $Actor.ChaosAbilityCooldown = 4
            return (New-AbilityResult $true ((Get-GameText 'Wagenfaehigkeiten.Klassenchaos0TicketsUngultigGegnerischer1Klasse') -f $madeIllegal))
        }
        default { return (New-AbilityResult $false (Get-GameText 'Wagenfaehigkeiten.UnbekannteWagenfahigkeit')) }
    }
}
