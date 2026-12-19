#requires -Version 5.1
<#
Passagiere.ps1 - Züge, Wagen, Passagiere und ihre Werte.
Diese Datei wird nur von Zug.psm1 geladen. Nicht direkt starten.
#>

# Eject-Passengers: Wirft zuerst Personen ohne gültige Tickets hinaus, danach ggf. weitere; reduziert HP und Schaden.
function Eject-Passengers($Train, [int]$Count) {
    # Nach dem Auswurf sinken HP UND Angriff; normale Treffer ändern nur HP.
    $remaining = $Count
    $lostHP = 0.0
    $wagons = @($Train.Wagons | Where-Object { -not $_.Derailed -and $_.Passengers -gt 0 })
    # 1) Verstösse zuerst: Passagiere ohne gültige Tickets verlassen den Zug.
    foreach ($w in @($wagons | Sort-Object InvalidTickets -Descending)) {
        if ($remaining -le 0) { break }
        $remove = [Math]::Min($remaining, [int]$w.InvalidTickets)
        $w.Passengers = [int]$w.Passengers - $remove
        $w.InvalidTickets = [int]$w.InvalidTickets - $remove
        $lostHP += $remove * $(if ($w.Kind -eq 'Second') { 2.0 } else { 1.3 })
        $remaining -= $remove
    }
    # 2) Falls nötig weitere Fahrgäste entfernen; HP und MaxHP sinken.
    foreach ($w in @($wagons | Sort-Object Passengers -Descending)) {
        if ($remaining -le 0) { break }
        $remove = [Math]::Min($remaining, [int]$w.Passengers)
        $w.Passengers = [int]$w.Passengers - $remove
        $lostHP += $remove * $(if ($w.Kind -eq 'Second') { 2.0 } else { 1.3 })
        $remaining -= $remove
    }
    $actual = $Count - $remaining
    $Train.HP = [Math]::Max(0, [int]$Train.HP - [int][Math]::Ceiling($lostHP))
    Clamp-HP $Train
    return $actual
}


# Add-Passengers: Lässt neue Personen einsteigen und erhöht die HP; Überfüllung bis 125% kann erlaubt sein.
function Add-Passengers($Train, [int]$Count, [bool]$AllowOvercrowding = $true) {
    $remaining = $Count
    $restored = 0.0
    foreach ($w in @($Train.Wagons | Where-Object { -not $_.Derailed -and $_.Capacity -gt 0 })) {
        if ($remaining -le 0) { break }
        $max = [int]$w.Capacity
        if ($AllowOvercrowding) { $max = [int][Math]::Ceiling($max * 1.25) }
        $space = [Math]::Max(0, $max - [int]$w.Passengers)
        $add = [Math]::Min($space, $remaining)
        $w.Passengers = [int]$w.Passengers + $add
        $w.InvalidTickets = [int]$w.InvalidTickets + [int][Math]::Floor($add * (Random-Number 5 20) / 100.0)
        $restored += $add * $(if ($w.Kind -eq 'Second') { 2.0 } else { 1.3 })
        $remaining -= $add
    }
    $Train.HP = [int]$Train.HP + [int][Math]::Ceiling($restored)
    Clamp-HP $Train
    return ($Count - $remaining)
}


# Use-PassengerItem: Verbraucht eine Schüler-/VIP-Gruppe; fügt passend zur Klasse neue Fahrgäste hinzu.
function Use-PassengerItem($Train, [string]$Type) {
    # Verbrauchbares Personen-Item: im Gegensatz zum Bahnhof überall nutzbar.
    if ($Type -eq 'S') { $kind = 'Second'; $amount = 6; $property = 'SchoolGroups' }
    elseif ($Type -eq 'V') { $kind = 'First'; $amount = 4; $property = 'VIPGroups' }
    else { return 'Unbekannter Personentyp.' }
    if ([int]$Train.$property -le 0) { return 'Keine solche Personengruppe im Inventar.' }
    foreach ($w in @($Train.Wagons)) {
        if ($w.Kind -ne $kind -or $w.Derailed) { continue }
        $maximum = [int][Math]::Ceiling($w.Capacity * 1.25)
        $add = [Math]::Min($amount, [Math]::Max(0, $maximum - [int]$w.Passengers))
        if ($add -le 0) { continue }
        $w.Passengers = [int]$w.Passengers + $add
        $Train.$property = [int]$Train.$property - 1
        $unitHP = if ($kind -eq 'Second') { 2.0 } else { 1.3 }
        $Train.HP = [int]$Train.HP + [int][Math]::Ceiling($add * $unitHP)
        Clamp-HP $Train
        return ('Personen-Item: +' + $add + ' Passagiere in ' + (Wagon-Label $w))
    }
    return 'Kein geeigneter aktiver Wagen mit Platz.'
}

