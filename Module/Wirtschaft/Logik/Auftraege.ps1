#requires -Version 7.6
<#
Auftraege: genau ein aktiver Auftrag und ein zeitlich begrenzter Vorteil.
Aufträge werden bei gewonnener oder verlorener Begegnung aktualisiert.
Kein Echtzeit-Timer: ein Einkaufs-Vorteil verfällt nach einer Anzahl Käufe.
#>
function Get-ContractCatalog {
    return @(
        [pscustomobject]@{ Id = 'Ersatzteile'; Name = (Get-GameText 'Vertraege.Ersatzteillieferung'); Goal = 2; Description = (Get-GameText 'Auftraege.2SiegeOhneEigeneWagenentgleisungDanach3'); MinimumReputation = 0 }
        [pscustomobject]@{ Id = 'Liefergarantie'; Name = (Get-GameText 'Vertraege.Liefergarantie'); Goal = 1; Description = (Get-GameText 'Auftraege.EinenGegnerMindestens2StufenUberDir'); MinimumReputation = 10 }
        [pscustomobject]@{ Id = 'Rahmenvertrag'; Name = (Get-GameText 'Vertraege.Rahmenvertrag'); Goal = 4; Description = (Get-GameText 'Auftraege.4SiegeOhneEigeneAuswurfeDurchBilletkontrolle'); MinimumReputation = 20 }
    )
}

function Start-SupplierContract($Game, [string]$Id) {
    [void](Initialize-EconomyState $Game)
    if ($null -ne $Game.Economy.ActiveContract -or $null -ne $Game.Economy.ActiveBenefit) { return $false }
    $definition = @(Get-ContractCatalog | Where-Object { $_.Id -eq $Id } | Select-Object -First 1)
    if ($definition.Count -eq 0 -or [int]$Game.Reputation -lt [int]$definition[0].MinimumReputation) { return $false }
    $Game.Economy.ActiveContract = [pscustomobject]@{ Id = $Id; Progress = 0 }
    return $true
}

function Update-SupplierContract($Game, [bool]$Victory, $Performance) {
    [void](Initialize-EconomyState $Game)
    $contract = $Game.Economy.ActiveContract
    if ($null -eq $contract) { return '' }
    $qualified = $false
    switch ([string]$contract.Id) {
        'Ersatzteile' { $qualified = ($Victory -and -not [bool]$Performance.PlayerDerailOccurred) }
        'Liefergarantie' { $qualified = ($Victory -and ([int]$Performance.EnemyLevel - [int]$Performance.PlayerLevel -ge 2)) }
        'Rahmenvertrag' { $qualified = ($Victory -and [int]$Performance.PlayerEjections -eq 0) }
    }
    if (-not $qualified) { return (Get-GameText 'Auftraege.LieferantenauftragKeineFortschrittsanderung') }
    $contract.Progress = [int]$contract.Progress + 1
    $definitions = @(Get-ContractCatalog | Where-Object { $_.Id -eq $contract.Id })
    if ($definitions.Count -eq 0) { return (Get-GameText 'Auftraege.LieferantenauftragDefinitionNichtGefunden') }
    $definition = $definitions[0]
    if ([int]$contract.Progress -lt [int]$definition.Goal) {
        return ((Get-GameText 'Auftraege.Lieferantenauftrag01Erfullt') -f $contract.Progress, $definition.Goal)
    }
    $benefit = [pscustomobject]@{
        Id = $contract.Id
        Product = '*'
        RemainingPurchases = 0
        DiscountPercent = 0
        FixedPrice = 0
    }
    switch ([string]$contract.Id) {
        'Ersatzteile' { $benefit.Product = 'Second'; $benefit.DiscountPercent = 15; $benefit.RemainingPurchases = 3 }
        'Liefergarantie' {
            $benefit.Product = 'First'
            $benefit.FixedPrice = Get-ShopPrice $Game 'First' 55
            $benefit.RemainingPurchases = 3
            $Game.Economy.Stock.First = [Math]::Max(3, [int]$Game.Economy.Stock.First + 2)
        }
        'Rahmenvertrag' { $benefit.Product = '*'; $benefit.DiscountPercent = 10; $benefit.RemainingPurchases = 5 }
    }
    $name = [string]$definition.Name
    $Game.Economy.ActiveBenefit = $benefit
    $Game.Economy.ActiveContract = $null
    $Game.Reputation = [Math]::Min(100, [int]$Game.Reputation + 5)
    return ((Get-GameText 'Auftraege.AuftragAbgeschlossen') + $name + (Get-GameText 'Auftraege.LieferantenvorteilFreigeschaltet'))
}

function Get-RegionCatalog {
    return @(
        [pscustomobject]@{ Id = 'Mittelland'; Name = 'Mittelland'; MinimumLevel = 1; MinimumReputation = 0 }
        [pscustomobject]@{ Id = 'Alpenraum'; Name = 'Alpenraum'; MinimumLevel = 3; MinimumReputation = 10 }
        [pscustomobject]@{ Id = 'Ostschweiz'; Name = 'Ostschweiz'; MinimumLevel = 5; MinimumReputation = 25 }
    )
}

function Select-GameRegion($Game, [string]$Id) {
    [void](Initialize-EconomyState $Game)
    $matches = @(Get-RegionCatalog | Where-Object { $_.Id -eq $Id } | Select-Object -First 1)
    if ($matches.Count -ne 1) { return $false }
    if ([int]$Game.Level -lt [int]$matches[0].MinimumLevel -or
        [int]$Game.Reputation -lt [int]$matches[0].MinimumReputation) { return $false }
    # Jede neue Region setzt den Sieg über den Boss der vorigen voraus.
    $requiredBoss = ''
    if ($Id -eq 'Alpenraum') { $requiredBoss = 'Mittelland' }
    if ($Id -eq 'Ostschweiz') { $requiredBoss = 'Alpenraum' }
    if ($requiredBoss -and $requiredBoss -notin @($Game.Economy.DefeatedBossRegions)) { return $false }
    $Game.Region = $Id
    return $true
}

function Get-BossUnlocked($Game) {
    [void](Initialize-EconomyState $Game)
    return ([int]$Game.Level -ge 2 -and [int]$Game.Wins -ge 3 -and
        [string]$Game.Region -notin @($Game.Economy.DefeatedBossRegions))
}
