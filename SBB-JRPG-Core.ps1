#requires -Version 5.1
<#
SBB JRPG - Game logic (shared by the game and the test runner).
Contains only function definitions. No gameplay begins when this is dot-sourced.

Edit combat, wagons, Depot, API and save logic here.
Run the game with SBB-JRPG-Main.ps1.
Run tests with SBB-JRPG-Tests.ps1.
#>

# Console presentation helpers. These do not alter the game's rules.
function Say([string]$Message) { Write-Host $Message }
function Clear-ScreenSafe { try { Clear-Host } catch {} }
function Show-Section([string]$Title) {
    Say ''
    Say ('=' * 72)
    Say ('  ' + $Title)
    Say ('=' * 72)
}
function Show-Subsection([string]$Title) {
    Say ''
    Say ('  ' + $Title)
    Say ('  ' + ('-' * 58))
}
function Show-MenuOption([string]$Key, [string]$Description) {
    Say ('    [{0}] {1}' -f $Key, $Description)
}
function Pause-Info([string]$Message = 'Weiter mit ENTER') { Read-Host $Message | Out-Null }
function Add-GameLog($Game, [string]$Message) {
    if ($null -eq $Game) { return }
    if ($null -eq $Game.EventLog) { $Game | Add-Member -NotePropertyName EventLog -NotePropertyValue @() -Force }
    $Game.EventLog = @($Message) + @($Game.EventLog | Select-Object -First 9)
}
function Show-RecentLog($Game) {
    if ($null -eq $Game -or $null -eq $Game.EventLog -or @($Game.EventLog).Count -eq 0) { return }
    Show-Subsection 'LETZTE MELDUNGEN'
    foreach ($entry in @($Game.EventLog | Select-Object -First 4)) { Say ('    - ' + $entry) }
}
function Random-Number([int]$Min, [int]$Max) { Get-Random -Minimum $Min -Maximum ($Max + 1) }
function Limit([int]$Value, [int]$Min, [int]$Max) { [Math]::Min($Max, [Math]::Max($Min, $Value)) }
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
function Wagon-Label($Wagon) {
    $name = switch ($Wagon.Kind) { 'Second' { '2. Klasse' } 'First' { '1. Klasse' } 'Restaurant' { 'Restaurant' } default { $Wagon.Kind } }
    if ([int]$Wagon.Decks -gt 1) { $name += ' (Doppelstock)' }
    return $name
}

function Wagon-EffectText($Wagon) {
    switch ($Wagon.Kind) {
        'Second' {
            if ([int]$Wagon.Decks -gt 1) { return 'Viele Plätze, viel HP, wenig Schaden. Doppelstock = extra Kapazität.' }
            return 'Viele Plätze, viel HP, wenig Schaden.'
        }
        'First' {
            if ([int]$Wagon.Decks -gt 1) { return 'Weniger Plätze, dafür hoher Schaden. Doppelstock = mehr Komfort-Plätze.' }
            return 'Weniger Plätze, dafür hoher Schaden.'
        }
        'Restaurant' { return 'Produziert pro eigener Runde 1 Essen. Essen heilt im Kampf.' }
        default { return 'Spezialwagen.' }
    }
}
function Person-ItemDescription([string]$Code) {
    switch ($Code) {
        'S' { return 'Schülergruppe: füllt einen aktiven 2.-Klasse-Wagen mit bis zu 6 Passagieren.' }
        'V' { return 'VIP-Gruppe: füllt einen aktiven 1.-Klasse-Wagen mit bis zu 4 Passagieren.' }
        default { return 'Unbekannter Personentyp.' }
    }
}
function Get-NextTrainEvolution($Train) {
    switch ([string]$Train.Category) {
        'S'  { return [pscustomobject]@{ Available = $true; Cost = 90; Label = 'S -> IR'; Result = 'InterRegio'; Description = 'Mehr Prestige; bessere Zugklasse.' } }
        'IR' { return [pscustomobject]@{ Available = $true; Cost = 140; Label = 'IR -> IC'; Result = 'InterCity'; Description = 'Höhere Zugklasse; letztes Haupt-Upgrade.' } }
        default { return [pscustomobject]@{ Available = $false; Cost = 0; Label = 'Maximal'; Result = 'Max'; Description = 'Höchste Klasse bereits erreicht.' } }
    }
}
function New-Train([string]$Name, [string]$Category, [object[]]$Wagons, [bool]$Inspector = $false) {
    $train = [pscustomobject]@{
        Name = $Name; Category = $Category; Wagons = @($Wagons)
        HP = 1; Energy = 6; MaxEnergy = 6; Food = 1; Money = 0
        Inspector = $Inspector; InspectorUpgrade = 0; InspectorCooldown = 0
        SchoolGroups = 0; VIPGroups = 0
        Guard = $false; FineTurns = 0; LastStationTurn = -99
    }
    $train.HP = (Get-Stats $train).MaxHP
    return $train
}
function Get-Stats($Train) {
    [double]$hp = 0
    [double]$damage = 0
    [int]$pax = 0
    [int]$capacity = 0
    [int]$excess = 0
    foreach ($w in @($Train.Wagons)) {
        if ($w.Derailed) { continue } # ALL wagon effects disappear when derailed.
        $p = [int]$w.Passengers
        $pax += $p
        $capacity += [int]$w.Capacity
        if ($p -gt [int]$w.Capacity) { $excess += ($p - [int]$w.Capacity) }
        switch ($w.Kind) {
            'Second' { $hp += $p * 2.0; $damage += $p * 0.35 }
            'First' { $hp += $p * 1.3; $damage += $p * 1.05 }
            'Restaurant' { } # Restaurant is support, not an attack wagon.
        }
    }
    # Train suffers an overcrowding attack penalty but gains passenger HP/capacity.
    if ($excess -gt 0) { $damage *= 0.75 }
    if ([int]$Train.FineTurns -gt 0) { $damage *= 0.85 }
    [pscustomobject]@{
        MaxHP = [Math]::Max(1, [int][Math]::Ceiling($hp))
        Attack = [Math]::Max(1, [int][Math]::Floor($damage))
        Passengers = $pax; Capacity = $capacity; Overcrowded = $excess
        ActiveWagons = @($Train.Wagons | Where-Object { -not $_.Derailed }).Count
    }
}
function Clamp-HP($Train) {
    $maximum = (Get-Stats $Train).MaxHP
    $Train.HP = Limit ([int]$Train.HP) 0 $maximum
}
function Deal-Damage($Victim, [int]$Amount, [int]$StagePenalty = 0) {
    $amount = [Math]::Max(0, $Amount - $StagePenalty)
    if ($Victim.Guard) { $amount = [int][Math]::Ceiling($amount / 2.0); $Victim.Guard = $false }
    if ((Get-Stats $Victim).Overcrowded -gt 0) { $amount = [int][Math]::Ceiling($amount * 1.15) }
    $Victim.HP = [Math]::Max(0, [int]$Victim.HP - $amount)
    return $amount
}
function Eject-Passengers($Train, [int]$Count) {
    # Remove invalid tickets first, then valid passengers if needed.
    # Passenger removals reduce HP AND ATK; ordinary HP damage does not.
    $remaining = $Count
    $lostHP = 0.0
    $wagons = @($Train.Wagons | Where-Object { -not $_.Derailed -and $_.Passengers -gt 0 })
    foreach ($w in @($wagons | Sort-Object InvalidTickets -Descending)) {
        if ($remaining -le 0) { break }
        $remove = [Math]::Min($remaining, [int]$w.InvalidTickets)
        $w.Passengers = [int]$w.Passengers - $remove
        $w.InvalidTickets = [int]$w.InvalidTickets - $remove
        $lostHP += $remove * $(if ($w.Kind -eq 'Second') { 2.0 } else { 1.3 })
        $remaining -= $remove
    }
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
function Derail-Wagon($Train, [int]$Index) {
    if ($Index -lt 0 -or $Index -ge @($Train.Wagons).Count) { return $false }
    $w = $Train.Wagons[$Index]
    if ($w.Derailed) { return $false }
    $w.Derailed = $true
    $w.RepairProgress = 0
    Clamp-HP $Train
    return $true
}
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
function Use-PassengerItem($Train, [string]$Type) {
    # Consumable people-group item: unlike a station, can be used anywhere.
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
function Attach-Wagon($Train, $Wagon) {
    $oldMaximum = (Get-Stats $Train).MaxHP
    $Train.Wagons = @($Train.Wagons) + @($Wagon)
    $newMaximum = (Get-Stats $Train).MaxHP
    $Train.HP = [int]$Train.HP + ($newMaximum - $oldMaximum)
    Clamp-HP $Train
}
function Has-Restaurant($Train) {
    return (@($Train.Wagons | Where-Object { $_.Kind -eq 'Restaurant' -and -not $_.Derailed }).Count -gt 0)
}
function New-Stage([string]$Name, [bool]$Station, [int]$Delay, [int]$Occupancy, [bool]$Construction) {
    [pscustomobject]@{ Name = $Name; Station = $Station; Delay = $Delay; Occupancy = $Occupancy; Construction = $Construction }
}
function Offline-Route {
    [pscustomobject]@{
        Source = 'OFFLINE / SIMULIERT'; Category = 'IR'; Formation = @(); FormationSource = 'SIMULIERT'
        Stages = @(
            (New-Stage 'Zürich HB (Bahnhof)' $true 2 2 $false),
            (New-Stage 'Freie Strecke (Baustelle)' $false 5 3 $true),
            (New-Stage 'Olten (Bahnhof)' $true 0 1 $false)
        )
    }
}
function Get-Route([bool]$ForceOffline) {
    if ($ForceOffline) { return (Offline-Route) }
    try {
        $url = 'https://transport.opendata.ch/v1/connections?from=' + [uri]::EscapeDataString($script:From) + '&to=' + [uri]::EscapeDataString($script:To) + '&limit=3'
        $data = Invoke-RestMethod -Uri $url -Method Get -TimeoutSec 10 -ErrorAction Stop
        $found = $null
        foreach ($con in @($data.connections)) {
            foreach ($section in @($con.sections)) {
                if ($null -ne $section.journey -and [string]$section.journey.category -match '^(S|R|RE|IR|IC|EC|ICE|TGV)') {
                    $found = [pscustomobject]@{ Connection = $con; Section = $section }; break
                }
            }
            if ($null -ne $found) { break }
        }
        if ($null -eq $found) { throw 'Keine Zugverbindung in der Antwort.' }
        $journey = $found.Section.journey
        $category = [string]$journey.category
        if ([string]::IsNullOrWhiteSpace($category)) { $category = 'IR' }
        $d = 0
        if ($null -ne $found.Section.departure -and $null -ne $found.Section.departure.delay) { $d = [Math]::Max(0, [int]$found.Section.departure.delay) }
        $occupancy = 0
        if ($null -ne $journey.capacity2nd) { $occupancy = [int]$journey.capacity2nd }
        if ($occupancy -lt 0) { $occupancy = 0 }
        $names = @()
        foreach ($stop in @($journey.passList)) {
            if ($null -ne $stop.station -and -not [string]::IsNullOrWhiteSpace([string]$stop.station.name)) { $names += [string]$stop.station.name }
        }
        if (@($names).Count -lt 2) {
            $names = @([string]$found.Section.departure.station.name, [string]$found.Section.arrival.station.name)
        }
        $first = [string]$names[0]
        $last = [string]$names[@($names).Count - 1]
        $middle = [string]$names[[int][Math]::Floor((@($names).Count - 1) / 2)]
        $stages = @(
            (New-Stage ($first + ' (Bahnhof)') $true $d $occupancy $false),
            (New-Stage ('Freie Strecke: ' + $first + ' - ' + $middle) $false $d $occupancy $false),
            (New-Stage ($last + ' (Bahnhof)') $true $d $occupancy $false)
        )
        return [pscustomobject]@{ Source = 'ECHT: Transport API (Stops, Verspätung, Auslastungsstufe)'; Category = $category; Formation = @(); FormationSource = 'SIMULIERT'; Stages = $stages }
    }
    catch {
        Say ('[API] Fahrplan nicht verfügbar: ' + $_.Exception.Message)
        Say '[API] Offline-Strecke wird verwendet.'
        return (Offline-Route)
    }
}
function Get-FormationTypes([string]$Key, [string]$TrainNumber, [string]$Evu) {
    # Official v2 formation API: requires a real TRAIN number, not an S-Bahn LINE number.
    # Only clearly identifiable class/restaurant labels are converted. Unknown elements
    # are ignored rather than presented as an accurate real-world wagon mapping.
    if ([string]::IsNullOrWhiteSpace($Key) -or $TrainNumber -notmatch '^\d{3,6}$') { return @() }
    try {
        $today = Get-Date -Format 'yyyy-MM-dd'
        $url = 'https://api.opentransportdata.swiss/formation/v2/formations_vehicle_based?evu=' + [uri]::EscapeDataString($Evu) + '&operationDate=' + $today + '&trainNumber=' + $TrainNumber
        $json = Invoke-RestMethod -Uri $url -Headers @{ Authorization = ('Bearer ' + $Key) } -TimeoutSec 10 -Method Get
        $types = @()
        foreach ($formation in @($json.formations)) {
            foreach ($vehicle in @($formation.formationVehicles)) {
                if ($null -eq $vehicle) { continue }
                $properties = $vehicle.vehicleProperties
                if ($null -eq $properties) { continue }
                # Conservative: only explicit textual markers. The API's vehicle model codes
                # alone are not enough to identify 1st / 2nd class without a mapping table.
                $raw = ($properties | ConvertTo-Json -Depth 8 -Compress)
                if ($raw -match '(?i)restaurant|speisewagen|"WR"') { $types += 'Restaurant' }
                elseif ($raw -match '(?i)first.?class|1\.klasse|"class"\s*:\s*"1"') { $types += 'First' }
                elseif ($raw -match '(?i)second.?class|2\.klasse|"class"\s*:\s*"2"') { $types += 'Second' }
            }
        }
        return @($types | Select-Object -First 5)
    }
    catch {
        Say ('[Formation API] Keine nutzbare Formation: ' + $_.Exception.Message)
        return @()
    }
}
function New-Enemy($Game) {
    $cat = [string]$Game.Route.Category
    $kinds = @()
    if (@($Game.Route.Formation).Count -gt 0) {
        $kinds = @($Game.Route.Formation)
    }
    else {
        switch -Regex ($cat) {
            '^S'  { $kinds = @('Second','Second','First'); break }
            '^IR' { $kinds = @('Second','First','Restaurant'); break }
            '^IC' { $kinds = @('First','Second','Restaurant','First'); break }
            default { $kinds = @('Second','First','Restaurant') }
        }
    }
    $wagons = @()
    foreach ($kind in $kinds) {
        $w = New-Wagon $kind
        # Synthetic passenger numbers. Occupancy input is only a coarse class-based forecast.
        if ($w.Kind -eq 'Second' -and $w.Capacity -gt 0 -and [int]$Game.Route.Stages[$Game.StageIndex].Occupancy -ge 3) {
            $w.Passengers = [int][Math]::Ceiling($w.Capacity * 1.1)
        }
        $wagons += $w
    }
    $enemy = New-Train ('Gegner-' + $cat) $cat $wagons $true
    $enemy.Money = 60
    return $enemy
}
function New-Game($Route) {
    $player = New-Train 'S-Bahn Helvetia' 'S' @((New-Wagon 'Second'), (New-Wagon 'First'), (New-Wagon 'Restaurant')) $true
    $player.Money = 120
    [pscustomobject]@{
        Version = 1; Player = $player; Route = $Route
        StageIndex = 0; InRun = $false; Battle = $null
        StationUnlocked = $false; Level = 1; XP = 0; Wins = 0; Losses = 0
        Ending = ''; EventLog = @()
    }
}
function Write-SaveBackup([string]$Path) {
    if (-not (Test-Path $Path)) { return }
    $backupDir = Join-Path (Split-Path -Parent $Path) 'backups'
    if (-not (Test-Path $backupDir)) { New-Item -ItemType Directory -Path $backupDir -Force | Out-Null }
    $base = [System.IO.Path]::GetFileNameWithoutExtension($Path)
    $ext = [System.IO.Path]::GetExtension($Path)
    for ($i = 3; $i -ge 1; $i--) {
        $src = Join-Path $backupDir ($base + '.backup' + $i + $ext)
        if (Test-Path $src) {
            if ($i -eq 3) { Remove-Item $src -Force }
            else { Copy-Item $src (Join-Path $backupDir ($base + '.backup' + ($i + 1) + $ext)) -Force }
        }
    }
    Copy-Item $Path (Join-Path $backupDir ($base + '.backup1' + $ext)) -Force
}
function Save-Game($Game) {
    $folder = Split-Path -Parent $script:SaveFile
    if ($folder -and -not (Test-Path $folder)) { New-Item -ItemType Directory -Path $folder -Force | Out-Null }
    if (Test-Path $script:SaveFile) { Write-SaveBackup $script:SaveFile }
    $content = ConvertTo-Json -InputObject $Game -Depth 24
    [System.IO.File]::WriteAllText($script:SaveFile, $content, (New-Object System.Text.UTF8Encoding($false)))
}
function Load-Game {
    if (-not (Test-Path $script:SaveFile)) { return $null }
    try {
        $loaded = Get-Content -Path $script:SaveFile -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($loaded.Version -ne 1 -or $null -eq $loaded.Player -or $null -eq $loaded.Route) { throw 'Falsches Saveformat' }
        return $loaded
    }
    catch { Say ('Savefile konnte nicht gelesen werden: ' + $_.Exception.Message); return $null }
}
function Show-BattleSummary($Game) {
    $pStats = Get-Stats $Game.Player
    $eStats = if ($null -ne $Game.Battle) { Get-Stats $Game.Battle.Enemy } else { $null }
    Show-Subsection 'KURZSTATUS'
    if ($null -ne $eStats) {
        Say ('    DU: {0,-18} HP {1,4}/{2,-4}  ATK {3,3}  Pax {4,3}/{5,-3}  EN {6}/{7}  Food {8}' -f $Game.Player.Name,$Game.Player.HP,$pStats.MaxHP,$pStats.Attack,$pStats.Passengers,$pStats.Capacity,$Game.Player.Energy,$Game.Player.MaxEnergy,$Game.Player.Food)
        Say ('    GEGNER: {0,-14} HP {1,4}/{2,-4}  ATK {3,3}  Pax {4,3}/{5,-3}  EN {6}/{7}  Food {8}' -f $Game.Battle.Enemy.Name,$Game.Battle.Enemy.HP,$eStats.MaxHP,$eStats.Attack,$eStats.Passengers,$eStats.Capacity,$Game.Battle.Enemy.Energy,$Game.Battle.Enemy.MaxEnergy,$Game.Battle.Enemy.Food)
    }
}
function Show-DepotTrainSummary($Train) {
    $stats = Get-Stats $Train
    Show-Subsection 'DEIN ZUG'
    Say ('    {0} [{1}]   CHF {2}   HP {3}/{4}   ATK {5}   Pax {6}/{7}   EN {8}/{9}   Food {10}' -f $Train.Name,$Train.Category,$Train.Money,$Train.HP,$stats.MaxHP,$stats.Attack,$stats.Passengers,$stats.Capacity,$Train.Energy,$Train.MaxEnergy,$Train.Food)
    $labels = @()
    $i = 1
    foreach ($w in @($Train.Wagons)) {
        $status = if ($w.Derailed) { 'ENTGLEIST' } else { 'ok' }
        $labels += ('{0}:{1} {2}/{3} {4}' -f $i,(Wagon-Label $w),$w.Passengers,$w.Capacity,$status)
        $i++
    }
    if ($labels.Count -gt 0) { Say ('    Wagen: ' + ($labels -join '  |  ')) }
    if ($stats.Overcrowded -gt 0) { Say ('    Überfüllung: +' + $stats.Overcrowded + ' Passagiere -> Angriffs-/Abwehrmalus') }
}
function Show-Train($Train) {

    $stats = Get-Stats $Train
    Say ('    {0}  [{1}]' -f $Train.Name, $Train.Category)
    Say ('      HP         {0,4} / {1,-4}    Angriff    {2}' -f $Train.HP,$stats.MaxHP,$stats.Attack)
    Say ('      Passagiere {0,4} / {1,-4}    Energie    {2}/{3}' -f $stats.Passengers,$stats.Capacity,$Train.Energy,$Train.MaxEnergy)
    Say ('      Essen      {0,4}           Geld       CHF {1}' -f $Train.Food,$Train.Money)
    if ($stats.Overcrowded -gt 0) {
        Say ('      ! ÜBERFÜLLT: +{0} Passagiere; Angriffs-/Abwehrmalus' -f $stats.Overcrowded)
    }
    Say ''
    Say '      WAGEN'
    $idx = 0
    foreach ($w in @($Train.Wagons)) {
        $status = if ($w.Derailed) { 'ENTGLEIST' } else { 'aktiv' }
        Say ('        [{0}] {1} - {2}' -f ($idx + 1),(Wagon-Label $w),$status)
        Say ('            Passagiere: {0}/{1}' -f $w.Passengers,$w.Capacity)
        if ($w.Derailed) {
            Say ('            Wiederanhängen: {0}/{1} Aktionen' -f $w.RepairProgress,$w.RepairNeeded)
        }
        $idx++
    }
}
function Show-Stage($Game) {
    $stage = $Game.Route.Stages[$Game.StageIndex]
    Show-Subsection ('STRECKE {0}/{1}: {2}' -f ($Game.StageIndex+1),@($Game.Route.Stages).Count,$stage.Name)
    $stationLabel = if ($stage.Station) { 'Ja' } else { 'Nein' }
    $constructionLabel = if ($stage.Construction) { 'Ja' } else { 'Nein' }
    Say ('    Bahnhof: {0}   |   Verspätung: {1} Min.' -f $stationLabel,$stage.Delay)
    Say ('    Auslastungsstufe: {0}   |   Baustelle: {1}' -f $stage.Occupancy,$constructionLabel)
    Say ('    Quelle: {0}' -f $Game.Route.Source)
    Say ('    Zugformation: {0}' -f $Game.Route.FormationSource)
}
function Begin-Battle($Game) {
    $enemy = New-Enemy $Game
    $Game.Player.LastStationTurn = -99
    $Game.Player.Guard = $false
    $Game.Battle = [pscustomobject]@{ Enemy = $enemy; Turn = 1; TurnStarted = 0; BattleLog = @() }
    Add-GameLog $Game ('Neuer Kampf gegen ' + $enemy.Name + ' gestartet.')
    Save-Game $Game
}
function Can-Use-Station($Game) {
    if (-not $Game.StationUnlocked) { return 'Station-Joker noch nicht freigeschaltet.' }
    if (-not $Game.Route.Stages[$Game.StageIndex].Station) { return 'Keine Station in diesem Streckenabschnitt.' }
    if ([int]$Game.Battle.Turn -le ([int]$Game.Player.LastStationTurn + 1)) { return 'Station-Joker darf nicht in aufeinanderfolgenden eigenen Zügen genutzt werden.' }
    return ''
}
function Use-Station($Game, [string]$Action, [int]$WagonIndex = -1) {
    $why = Can-Use-Station $Game
    if ($why) { return $why }
    $player = $Game.Player
    $message = ''
    switch ($Action) {
        'P' {
            $amount = Add-Passengers $player 12 $true
            $message = ('Bahnhof: +' + $amount + ' Passagiere (maximal 125% je Wagen).')
        }
        'E' {
            $player.Energy = [int]$player.MaxEnergy
            $message = 'Bahnhof: Energie vollständig aufgefüllt.'
        }
        'R' {
            if ($WagonIndex -lt 0 -or $WagonIndex -ge @($player.Wagons).Count -or -not $player.Wagons[$WagonIndex].Derailed) { return 'Ungültiger/aktiver Wagen.' }
            $w = $player.Wagons[$WagonIndex]
            $w.RepairProgress = [int]$w.RepairProgress + 1
            if ($w.RepairProgress -ge $w.RepairNeeded) {
                $w.Derailed = $false
                $w.RepairProgress = 0
                # HP contribution is temporarily suppressed by derailment.
                # Return it on reattachment; earlier combat damage remains meaningful.
                $hpPerPassenger = if ($w.Kind -eq 'Second') { 2.0 } elseif ($w.Kind -eq 'First') { 1.3 } else { 0.0 }
                $player.HP = [int]$player.HP + [int][Math]::Ceiling($w.Passengers * $hpPerPassenger)
                Clamp-HP $player
                $message = 'Bahnhof: Wagen wieder angehängt! Alle Effekte sind zurück.'
            }
            else { $message = ('Bahnhof: Wiederanhängen ' + $w.RepairProgress + '/' + $w.RepairNeeded + '. Noch keine Waggoneffekte.') }
        }
        default { return 'Unbekannte Bahnhofaktion.' }
    }
    $player.LastStationTurn = [int]$Game.Battle.Turn
    return $message
}
function Inspector-Check($Source, $Target) {
    if (-not $Source.Inspector) { return 'Kein Kontrolleur im Personal-Slot.' }
    if ($Source.InspectorCooldown -gt 0) { return 'Kontrolleur ist noch im Cooldown.' }
    $Source.InspectorCooldown = 3
    # Invalid tickets are generated and stored per wagon (NOT from any real API).
    $invalid = 0
    foreach ($w in @($Target.Wagons)) {
        if (-not $w.Derailed) { $invalid += [int]$w.InvalidTickets }
    }
    if ($invalid -le 0) { return 'Billetkontrolle: Alle Tickets gültig / keine Verstösse.' }
    $pax = [Math]::Max(1, (Get-Stats $Target).Passengers)
    $chance = Limit (40 + [int][Math]::Floor(100.0 * $invalid / $pax) - ([int]$Target.InspectorUpgrade * 12)) 10 85
    if ((Random-Number 1 100) -gt $chance) { return 'Billetkontrolle: Keine Verstösse entdeckt.' }
    $roll = Random-Number 1 100
    if ($roll -le 45) {
        $fine = Random-Number 5 12
        $Target.Money = [Math]::Max(0, [int]$Target.Money - $fine)
        $Target.FineTurns = 2
        return ('Billetkontrolle: CHF ' + $fine + ' Busse und 2 Züge -15% Angriff.')
    }
    elseif ($roll -le 85) {
        $n = Eject-Passengers $Target ([Math]::Min($invalid, (Random-Number 3 7)))
        return ('Billetkontrolle: ' + $n + ' Personen hinausgeworfen. HP UND Schaden können sinken.')
    }
    else {
        $n = Eject-Passengers $Target ([Math]::Min($invalid, (Random-Number 2 4)))
        $fine = Random-Number 4 9
        $Target.Money = [Math]::Max(0, [int]$Target.Money - $fine)
        return ('Billetkontrolle: ' + $n + ' Personen entfernt und CHF ' + $fine + ' Busse.')
    }
}
function Action-Attack($Attacker, $Victim, $Stage) {
    $power = (Get-Stats $Attacker).Attack
    if ($Stage.Construction) { $power = [Math]::Max(1, [int][Math]::Floor($power * 0.85)) }
    if ([int]$Stage.Delay -ge 3) { $power = [Math]::Max(1, [int][Math]::Floor($power * 0.90)) }
    $damage = [Math]::Max(2, [int][Math]::Floor($power * (Random-Number 65 95) / 100.0))
    $dealt = Deal-Damage $Victim $damage 0
    return ('{0} greift an: {1} HP Schaden.' -f $Attacker.Name,$dealt)
}
function Action-Derail($Attacker, $Victim, [int]$Index) {
    if ($Attacker.Energy -lt 2) { return 'Nicht genug Energie (2 erforderlich).' }
    if ($Index -lt 0 -or $Index -ge @($Victim.Wagons).Count -or $Victim.Wagons[$Index].Derailed) { return 'Ungültiges Ziel.' }
    $Attacker.Energy = [int]$Attacker.Energy - 2
    $small = Deal-Damage $Victim 4
    if ((Random-Number 1 100) -le 60) {
        [void](Derail-Wagon $Victim $Index)
        return ('Rangiermanöver: ' + (Wagon-Label $Victim.Wagons[$Index]) + ' entgleist! Alle Effekte aus. (+' + $small + ' HP-Schaden)')
    }
    return ('Rangiermanöver gescheitert. Nur ' + $small + ' HP Schaden.')
}
function Turn-Start($Game) {
    $p = $Game.Player
    if (Has-Restaurant $p) {
        $p.Food = [Math]::Min(5, [int]$p.Food + 1)
        Say 'Restaurantwagen produziert +1 Essen.'
    }
    if ($p.InspectorCooldown -gt 0) { $p.InspectorCooldown-- }
    if ($p.FineTurns -gt 0) { $p.FineTurns-- }
}
function Enemy-Turn($Game) {
    $e = $Game.Battle.Enemy
    $p = $Game.Player
    if ($e.HP -le 0 -or $p.HP -le 0) { return }
    if ($e.InspectorCooldown -gt 0) { $e.InspectorCooldown-- }
    if ($e.FineTurns -gt 0) { $e.FineTurns-- }
    if (Has-Restaurant $e) { $e.Food = [Math]::Min(5, [int]$e.Food + 1) }
    $active = @($p.Wagons | Where-Object { -not $_.Derailed })
    $roll = Random-Number 1 100
    if ($roll -le 18 -and $e.InspectorCooldown -eq 0) {
        Say ('[Gegner] ' + (Inspector-Check $e $p))
    }
    elseif ($roll -le 38 -and $e.Energy -ge 2 -and $active.Count -gt 1) {
        $candidates = @()
        for ($i=0; $i -lt @($p.Wagons).Count; $i++) { if (-not $p.Wagons[$i].Derailed) { $candidates += $i } }
        $target = $candidates | Get-Random
        Say ('[Gegner] ' + (Action-Derail $e $p $target))
    }
    elseif ($roll -le 48 -and $e.Food -gt 0 -and $e.HP -lt (Get-Stats $e).MaxHP - 12) {
        $e.Food--
        $e.HP = Limit ([int]$e.HP + 15) 0 (Get-Stats $e).MaxHP
        Say '[Gegner] Restaurant: +15 HP.'
    }
    else { Say ('[Gegner] ' + (Action-Attack $e $p $Game.Route.Stages[$Game.StageIndex])) }
}
function End-Battle($Game) {
    $p = $Game.Player
    $e = $Game.Battle.Enemy
    if ($e.HP -le 0) {
        Say 'SIEG! +35 CHF / +25 XP.'
        $p.Money = [int]$p.Money + 35
        $Game.XP = [int]$Game.XP + 25
        $Game.Wins = [int]$Game.Wins + 1
        if ($Game.XP -ge $Game.Level * 50) { $Game.Level++; Say ('LEVEL UP! Level ' + $Game.Level) }
        Restore-Wagons $p
        $Game.StageIndex++
        if ($Game.StageIndex -ge @($Game.Route.Stages).Count) {
            $Game.Ending = 'SIEG: Strecke abgeschlossen!'
            $Game.InRun = $false
            $Game.StageIndex = 0
            Say $Game.Ending
        }
    }
    else {
        Say 'NIEDERLAGE! Zurück zum Depot, -10 CHF.'
        $p.Money = [Math]::Max(0, [int]$p.Money - 10)
        $Game.Losses++
        $Game.InRun = $false
        $Game.StageIndex = 0
        $Game.Ending = 'NIEDERLAGE'
        Restore-Wagons $p
    }
    $Game.Battle = $null
    Save-Game $Game
}
function Read-Choice([string]$Prompt) {
    $answer = Read-Host $Prompt
    return ([string]$answer).Trim().ToUpperInvariant()
}
function Battle-Loop($Game) {
    while ($null -ne $Game.Battle) {
        $p = $Game.Player; $e = $Game.Battle.Enemy
        $stage = $Game.Route.Stages[$Game.StageIndex]
        Clear-ScreenSafe
        Show-Section ('KAMPF - RUNDE ' + $Game.Battle.Turn)
        Show-Stage $Game
        Show-BattleSummary $Game
        Show-RecentLog $Game
        if ($Game.Battle.TurnStarted -ne $Game.Battle.Turn) {
            Turn-Start $Game
            $Game.Battle.TurnStarted = $Game.Battle.Turn
            Save-Game $Game
        }
        Show-Subsection 'AKTION WÄHLEN'
        Show-MenuOption '1' 'Angriff'
        Show-MenuOption '2' 'Wagen entgleisen lassen (2 Energie)'
        Show-MenuOption '3' 'Billetkontrolleur einsetzen'
        Show-MenuOption '4' 'Essen verwenden (+20 HP)'
        Show-MenuOption '5' 'Bahnhof-Joker'
        Show-MenuOption '6' 'Verteidigen (nächster Treffer halbiert)'
        Show-MenuOption '7' 'Personengruppe einsetzen (S / V)'
        Show-MenuOption '8' 'Details zu allen Wagen anzeigen'
        Show-MenuOption '0' 'Rückzug'
        Say ''
        Say ('    Inventar: Schülergruppen {0} | VIP-Gruppen {1} | Kontrolleur-CD {2}' -f $p.SchoolGroups,$p.VIPGroups,$p.InspectorCooldown)
        Say ''
        $choice = Read-Choice '  Aktion'
        $used = $false
        switch ($choice) {
            '1' { $msg = Action-Attack $p $e $stage; Say $msg; Add-GameLog $Game $msg; $used = $true }
            '2' {
                $target = Read-Choice 'Gegner-Wagennummer'
                if ($target -match '^\d+$') {
                    $index = [int]$target - 1
                    if ($p.Energy -ge 2 -and $index -ge 0 -and $index -lt @($e.Wagons).Count -and -not $e.Wagons[$index].Derailed) { $msg = Action-Derail $p $e $index; Say $msg; Add-GameLog $Game $msg; $used = $true }
                    else { Say 'Nicht genug Energie oder ungültiger/entgleister Wagen.'; Pause-Info }
                }
            }
            '3' {
                if ($p.Inspector -and $p.InspectorCooldown -eq 0) { $msg = Inspector-Check $p $e; Say $msg; Add-GameLog $Game $msg; $used = $true }
                else { Say 'Kontrolleur nicht bereit.'; Pause-Info }
            }
            '4' {
                if ($p.Food -gt 0) { $p.Food--; $p.HP = Limit ([int]$p.HP + 20) 0 (Get-Stats $p).MaxHP; $msg = 'Essen: +20 HP (bis Maximum).'; Say $msg; Add-GameLog $Game $msg; $used = $true }
                else { Say 'Kein Essen vorhanden.'; Pause-Info }
            }
            '5' {
                $reason = Can-Use-Station $Game
                if ($reason) { Say $reason; Pause-Info }
                else {
                    Clear-ScreenSafe
                    Show-Section 'BAHNHOF-JOKER'
                    Show-Stage $Game
                    Show-MenuOption 'P' 'Passagiere aufnehmen (+12, bis 125% pro Wagen)'
                    Show-MenuOption 'E' 'Energie vollständig auffüllen'
                    Show-MenuOption 'R' 'Entgleisten Wagen schrittweise wieder anhängen'
                    Say ''
                    $option = Read-Choice '  Bahnhofaktion'
                    $index = -1
                    if ($option -eq 'R') {
                        Show-Train $p
                        $answer = Read-Choice 'Eigene Wagennummer'
                        if ($answer -match '^\d+$') { $index = [int]$answer - 1 }
                    }
                    $result = Use-Station $Game $option $index
                    Say $result
                    if ($result -like 'Bahnhof:*') { Add-GameLog $Game $result; $used = $true } else { Pause-Info }
                }
            }
            '6' { $p.Guard = $true; $msg = 'Defensive Haltung: nächster Treffer halbiert.'; Say $msg; Add-GameLog $Game $msg; $used = $true }
            '7' {
                Clear-ScreenSafe
                Show-Section 'PERSONENGRUPPEN'
                Say ('    [S] Schülergruppe   - ' + (Person-ItemDescription 'S'))
                Say ('    [V] VIP-Gruppe      - ' + (Person-ItemDescription 'V'))
                Say ''
                $type = Read-Choice '  Personengruppe'
                $result = Use-PassengerItem $p $type
                Say $result
                if ($result -like 'Personen-Item:*') { Add-GameLog $Game $result; $used = $true } else { Pause-Info }
            }
            '8' { Clear-ScreenSafe; Show-Section 'DETAILS'; Show-Subsection 'DEIN ZUG'; Show-Train $p; Show-Subsection 'GEGNER'; Show-Train $e; Pause-Info }
            '0' {
                $msg = 'Rückzug: Kampf ohne Belohnung abgebrochen.'
                Say $msg
                Add-GameLog $Game $msg
                Restore-Wagons $p
                $Game.Battle = $null
                $Game.InRun = $false
                $Game.StageIndex = 0
                Save-Game $Game
            }
            default { Say 'Ungültige Eingabe; kein Zug verbraucht.'; Pause-Info }
        }
        if ($null -eq $Game.Battle) { break }
        if (-not $used) { continue }
        Save-Game $Game
        if ($e.HP -le 0 -or $p.HP -le 0) { End-Battle $Game; break }
        Say ''
        Show-Subsection 'GEGNERZUG'
        Enemy-Turn $Game
        if ($e.HP -le 0 -or $p.HP -le 0) { End-Battle $Game; break }
        $Game.Battle.Turn++
        Save-Game $Game
    }
}
function Buy-Item($Game, [int]$Cost) {
    if ($Game.Player.Money -lt $Cost) { Say ('Zu teuer. Benötigt: CHF ' + $Cost); return $false }
    $Game.Player.Money -= $Cost
    return $true
}
function Depot-Loop($Game) {
    while ($true) {
        $evo = Get-NextTrainEvolution $Game.Player
        $stationStatus = if ($Game.StationUnlocked) { 'Freigeschaltet' } else { 'Gesperrt' }
        Clear-ScreenSafe
        Show-Section 'DEPOT / SHOP'
        Show-DepotTrainSummary $Game.Player
        Say ('    Bahnhof-Joker: ' + $stationStatus + '   |   Billet-Compliance-Stufe: ' + $Game.Player.InspectorUpgrade)
        Show-RecentLog $Game

        Show-Subsection 'WAGEN KAUFEN'
        Say '    [1] 2. Klasse     CHF 45   Robuster Standardwagen: viele Passagiere, viel HP, wenig Schaden.'
        Say '    [2] 1. Klasse     CHF 55   Komfortwagen: weniger Plätze, dafür hoher Schaden pro Passagier.'
        Say '    [3] Restaurant    CHF 75   Supportwagen: produziert 1 Essen pro Runde im Kampf.'

        Show-Subsection 'UPGRADES / EVOS'
        Say '    [4] Doppelstock   CHF 65   1./2.-Klasse-Wagen auf 2 Stockwerke aufwerten; mehr Kapazität.'
        Say '    [5] Compliance    CHF 35   Weniger ungültige Tickets; Kontrollen werden sicherer.'
        Say ('    [6] Bahnhof-Joker ' + $(if ($Game.StationUnlocked) { '--- bereits frei' } else { 'CHF 50   Erlaubt Stationsaktionen in Bahnhof-Stages.' }))
        if ($evo.Available) {
            Say ('    [7] Zug-Evolution CHF ' + $evo.Cost + '   ' + $evo.Label + '   - ' + $evo.Description)
        } else {
            Say '    [7] Zug-Evolution ---      Maximalstufe bereits erreicht.'
        }

        Show-Subsection 'VERSORGUNG / PERSONEN'
        Say '    [8] Service gratis         Stellt HP, Energie, Wagons und Standard-Passagiere wieder her.'
        Say '    [9] Schülergruppe CHF 12   Einsetzbares Personen-Item für 2.-Klasse-Wagen.'
        Say '    [A] VIP-Gruppe     CHF 15   Einsetzbares Personen-Item für 1.-Klasse-Wagen.'

        Say ''
        Show-MenuOption 'D' 'Wagendetails anzeigen'
        Show-MenuOption '0' 'Zurück zum Hauptmenü'
        Say ''
        $choice = Read-Choice '  Depot'
        switch ($choice) {
            '1' { if (Buy-Item $Game 45) { Attach-Wagon $Game.Player (New-Wagon 'Second'); $msg = '2.-Klasse-Wagen gekauft.'; Say $msg; Add-GameLog $Game $msg } }
            '2' { if (Buy-Item $Game 55) { Attach-Wagon $Game.Player (New-Wagon 'First'); $msg = '1.-Klasse-Wagen gekauft.'; Say $msg; Add-GameLog $Game $msg } }
            '3' { if (Buy-Item $Game 75) { Attach-Wagon $Game.Player (New-Wagon 'Restaurant'); $msg = 'Restaurantwagen gekauft.'; Say $msg; Add-GameLog $Game $msg } }
            '4' {
                Show-Train $Game.Player
                $pick = Read-Choice 'Wagenindex (nur 1./2. Klasse, ein Stock)'
                if ($pick -match '^\d+$') {
                    $index = [int]$pick - 1
                    if ($index -ge 0 -and $index -lt @($Game.Player.Wagons).Count) {
                        $w = $Game.Player.Wagons[$index]
                        if ($w.Kind -ne 'Restaurant' -and $w.Decks -eq 1) {
                            if (Buy-Item $Game 65) { $w.Decks = 2; $w.Capacity *= 2; $msg = 'Evolution! Doppelstock mit mehr Kapazität.'; Say $msg; Add-GameLog $Game $msg }
                        } else { Say 'Wagen kann nicht evolvieren.'; Pause-Info }
                    }
                }
            }
            '5' {
                if ($Game.Player.InspectorUpgrade -lt 3) {
                    if (Buy-Item $Game 35) { $Game.Player.InspectorUpgrade++; foreach ($w in @($Game.Player.Wagons)) { $w.InvalidTickets = [int][Math]::Floor($w.InvalidTickets * 0.75) }; $msg = 'Ticket-Compliance verbessert: weniger Schwarzfahrer und Strafrisiko.'; Say $msg; Add-GameLog $Game $msg }
                }
                else { Say 'Upgrade schon maximal.'; Pause-Info }
            }
            '6' {
                if ($Game.StationUnlocked) { Say 'Schon freigeschaltet.'; Pause-Info }
                elseif (Buy-Item $Game 50) { $Game.StationUnlocked = $true; $msg = 'Bahnhof-Joker freigeschaltet!'; Say $msg; Add-GameLog $Game $msg }
            }
            '7' {
                if ($Game.Player.Category -eq 'S') {
                    if (Buy-Item $Game 90) { $Game.Player.Category = 'IR'; $Game.Player.Name = 'InterRegio Helvetia'; $msg = 'Zug evolviert zu InterRegio!'; Say $msg; Add-GameLog $Game $msg }
                }
                elseif ($Game.Player.Category -eq 'IR') {
                    if (Buy-Item $Game 140) { $Game.Player.Category = 'IC'; $Game.Player.Name = 'InterCity Helvetia'; $msg = 'Zug evolviert zu InterCity!'; Say $msg; Add-GameLog $Game $msg }
                }
                else { Say 'Höchste Klasse erreicht.'; Pause-Info }
            }
            '8' {
                Restore-Wagons $Game.Player
                foreach ($w in @($Game.Player.Wagons)) { $w.Passengers = [int][Math]::Floor($w.Capacity * 0.85); $w.InvalidTickets = [int][Math]::Floor($w.Passengers * 0.10) }
                $Game.Player.HP = (Get-Stats $Game.Player).MaxHP
                $Game.Player.Energy = $Game.Player.MaxEnergy
                $msg = 'Zug instandgesetzt und Passagiere neu aufgenommen.'
                Say $msg
                Add-GameLog $Game $msg
            }
            '9' { if (Buy-Item $Game 12) { $Game.Player.SchoolGroups++; $msg = 'Schülergruppe ins Inventar gelegt.'; Say $msg; Add-GameLog $Game $msg } }
            'A' { if (Buy-Item $Game 15) { $Game.Player.VIPGroups++; $msg = 'VIP-Gruppe ins Inventar gelegt.'; Say $msg; Add-GameLog $Game $msg } }
            'D' {
                Clear-ScreenSafe
                Show-Section 'WAGENDETAILS'
                $i = 1
                foreach ($w in @($Game.Player.Wagons)) {
                    Say ('    [' + $i + '] ' + (Wagon-Label $w))
                    Say ('        Status: ' + $(if ($w.Derailed) { 'ENTGLEIST' } else { 'aktiv' }) + '   Passagiere: ' + $w.Passengers + '/' + $w.Capacity)
                    Say ('        Effekt: ' + (Wagon-EffectText $w))
                    Say ''
                    $i++
                }
                Pause-Info
            }
            '0' { Save-Game $Game; return }
            default { Say 'Ungültige Eingabe.'; Pause-Info }
        }
        Save-Game $Game
    }
}
