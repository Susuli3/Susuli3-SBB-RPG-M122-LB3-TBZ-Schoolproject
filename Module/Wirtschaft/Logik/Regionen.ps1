#requires -Version 7.6
# Regionale Freischaltungen und Boss-Voraussetzungen.

function Get-RegionCatalog {
    return @(
        [pscustomobject]@{ Id = 'Mittelland'; Name = 'Mittelland'; MinimumLevel = 1; MinimumReputation = 0 }
        [pscustomobject]@{ Id = 'Alpenraum'; Name = 'Alpenraum'; MinimumLevel = 3; MinimumReputation = 10 }
        [pscustomobject]@{ Id = 'Ostschweiz'; Name = 'Ostschweiz'; MinimumLevel = 5; MinimumReputation = 25 }
    )
}

# Regionale Voraussetzungen werden in der Regel geprüft, auch wenn die Menüoption bereits gesperrt erscheint.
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

# Freischaltung ist eine Berechnung aus dem Fortschritt; die Oberfläche kann sie ohne Zustandsänderung abfragen.
function Get-BossUnlocked($Game) {
    [void](Initialize-EconomyState $Game)
    return ([int]$Game.Level -ge 2 -and [int]$Game.Wins -ge 3 -and
        [string]$Game.Region -notin @($Game.Economy.DefeatedBossRegions))
}
