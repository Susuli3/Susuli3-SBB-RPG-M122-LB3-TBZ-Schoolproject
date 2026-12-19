#requires -Version 7.6
# Regionale Freischaltungen und Boss-Voraussetzungen.

function Get-RegionCatalog {
    return @(
        [pscustomobject]@{ Id = 'Mittelland'; Name = 'Mittelland'; MinimumLevel = 1; MinimumReputation = 0; RequiredBoss = '' }
        [pscustomobject]@{ Id = 'Alpenraum'; Name = 'Alpenraum'; MinimumLevel = 3; MinimumReputation = 10; RequiredBoss = 'Mittelland' }
        [pscustomobject]@{ Id = 'Ostschweiz'; Name = 'Ostschweiz'; MinimumLevel = 5; MinimumReputation = 25; RequiredBoss = 'Alpenraum' }
    )
}

# Eine gemeinsame, rein lesende Prüfung für Weltkarte und bisheriges Menü.
function Test-RegionAccess($Game, [string]$Id) {
    $region = Get-RegionCatalog | Where-Object Id -eq $Id | Select-Object -First 1
    if ($null -eq $region) { return $false }
    return ([int]$Game.Level -ge $region.MinimumLevel -and
        [int]$Game.Reputation -ge $region.MinimumReputation -and
        (-not $region.RequiredBoss -or $region.RequiredBoss -in @($Game.Economy.DefeatedBossRegions)))
}

function Select-GameRegion($Game, [string]$Id) {
    [void](Initialize-EconomyState $Game)
    if (-not (Test-RegionAccess $Game $Id)) { return $false }
    $Game.Region = $Id
    return $true
}

# Freischaltung ist eine Berechnung aus dem Fortschritt; die Oberfläche kann sie ohne Zustandsänderung abfragen.
function Get-BossUnlocked($Game) {
    [void](Initialize-EconomyState $Game)
    return ([int]$Game.Level -ge 2 -and [int]$Game.Wins -ge 3 -and
        [string]$Game.Region -notin @($Game.Economy.DefeatedBossRegions))
}
