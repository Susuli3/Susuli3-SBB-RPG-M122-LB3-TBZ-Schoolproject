#requires -Version 5.1
<#
ZUG, WAGEN, PASSAGIERE UND WERTE
Die Datenstruktur eines Zuges und alle aus Passagieren abgeleiteten Werte.
Wichtig: Normaler HP-Schaden verändert den Angriff nicht.
Entfernte Passagiere verändern dagegen HP-Obergrenze und Angriff.
#>

# Random-Number: Zufallszahl zwischen Min und Max, beide Grenzen eingeschlossen.
function Random-Number([int]$Min, [int]$Max) { Get-Random -Minimum $Min -Maximum ($Max + 1) }

# Limit: Klemmt einen Zahlenwert auf ein Minimum und Maximum (z.B. HP).
function Limit([int]$Value, [int]$Min, [int]$Max) { [Math]::Min($Max, [Math]::Max($Min, $Value)) }

# New-Wagon: Erstellt einen Wagen als Objekt: Klasse, Etagen, Kapazität, Passagiere, Ticketstatus und Reparatur.
function New-Wagon([string]$Kind, [int]$Decks = 1, [int]$Passengers = -1) {
    $capacity = switch ($Kind) { 'Second' { 40 } 'First' { 24 } 'Restaurant' { 0 } default { 0 } }
    $capacity *= $Decks
    if ($Passengers -lt 0) { $Passengers = [int][Math]::Floor($capacity * 0.85) }
    [pscustomobject]@{
        Id = [guid]::NewGuid().ToString('N').Substring(0, 8)
        Kind = $Kind
        Decks = $Decks
        Capacity = $capacity
        Passengers = $Passengers
        InvalidTickets = [int][Math]::Floor($Passengers * (Random-Number 5 22) / 100.0)
        Derailed = $false
        RepairProgress = 0
        RepairNeeded = 2
    }
}

# Get-NextTrainEvolution: Berechnet Anzeige und Preis der NÄCHSTEN Zugklasse; nicht zufällig.
function Get-NextTrainEvolution($Train) {
    switch ([string]$Train.Category) {
        'S'  { return [pscustomobject]@{ Available = $true; Cost = 90; Label = 'S -> IR'; Result = 'InterRegio'; Description = 'Mehr Prestige; bessere Zugklasse.' } }
        'IR' { return [pscustomobject]@{ Available = $true; Cost = 140; Label = 'IR -> IC'; Result = 'InterCity'; Description = 'Höhere Zugklasse; letztes Haupt-Upgrade.' } }
        default { return [pscustomobject]@{ Available = $false; Cost = 0; Label = 'Maximal'; Result = 'Max'; Description = 'Höchste Klasse bereits erreicht.' } }
    }
}

# New-Train: Setzt Wagen zu einem Zug zusammen und legt Ressourcen/Startwerte fest.
function New-Train([string]$Name, [string]$Category, [object[]]$Wagons, [bool]$Inspector = $false) {
    $train = [pscustomobject]@{
        Name = $Name; Category = $Category; Wagons = @($Wagons)
        HP = 1; Energy = 6; MaxEnergy = 6; Food = 1; Money = 0
        AttackMultiplier = 1.0 # Gegner-Balancing; Spieler starten mit Faktor 1.0.
        Inspector = $Inspector; InspectorUpgrade = 0; InspectorCooldown = 0
        SchoolGroups = 0; VIPGroups = 0
        Guard = $false; FineTurns = 0; LastStationTurn = -99
    }
    $train.HP = (Get-Stats $train).MaxHP
    return $train
}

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
    # Gegner können einen höheren Schadensfaktor haben. Der Faktor wird
    # beim Gegner-Spawn gesetzt und bleibt innerhalb des Kampfs konstant.
    # Alte Saves ohne AttackMultiplier werden wie Faktor 1.0 behandelt.
    $faktor = 1.0
    if ($null -ne $Train.PSObject.Properties['AttackMultiplier']) {
        if ([double]$Train.AttackMultiplier -gt 0) { $faktor = [double]$Train.AttackMultiplier }
    }
    $damage *= $faktor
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

# Derail-Wagon: Markiert einen Wagen als entgleist; er verliert alle passiven Effekte bis zum Wiederanhängen.
function Derail-Wagon($Train, [int]$Index) {
    if ($Index -lt 0 -or $Index -ge @($Train.Wagons).Count) { return $false }
    $w = $Train.Wagons[$Index]
    if ($w.Derailed) { return $false }
    $w.Derailed = $true
    $w.RepairProgress = 0
    Clamp-HP $Train
    return $true
}

# Restore-Wagons: Hängt nach dem Kampf alle entgleisten Wagen wieder an und gibt ihre HP-Beiträge zurück.
function Restore-Wagons($Train) {
    $restoreHP = 0
    foreach ($w in @($Train.Wagons)) {
        if ($w.Derailed) {
            $mult = if ($w.Kind -eq 'Second') { 2.0 } elseif ($w.Kind -eq 'First') { 1.3 } else { 0.0 }
            $restoreHP += [int][Math]::Ceiling($w.Passengers * $mult)
        }
        $w.Derailed = $false; $w.RepairProgress = 0
    }
    $Train.HP = [int]$Train.HP + $restoreHP
    Clamp-HP $Train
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

# Attach-Wagon: Fügt einen gekauften Wagen hinzu und erhöht die HP um den neu gewonnenen MaxHP-Anteil.
function Attach-Wagon($Train, $Wagon) {
    $oldMaximum = (Get-Stats $Train).MaxHP
    $Train.Wagons = @($Train.Wagons) + @($Wagon)
    $newMaximum = (Get-Stats $Train).MaxHP
    $Train.HP = [int]$Train.HP + ($newMaximum - $oldMaximum)
    Clamp-HP $Train
}

# Has-Restaurant: Prüft, ob mindestens ein NICHT entgleister Restaurantwagen vorhanden ist.
function Has-Restaurant($Train) {
    return (@($Train.Wagons | Where-Object { $_.Kind -eq 'Restaurant' -and -not $_.Derailed }).Count -gt 0)
}
