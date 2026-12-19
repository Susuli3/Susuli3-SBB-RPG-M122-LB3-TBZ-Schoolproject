#requires -Version 7.6
# Die Karriere speichert erreichte Ziele, keine bloss vorgemerkten Fahrten.
function Get-EvolutionProgress($Game) {
    $evo = Get-NextTrainEvolution $Game.Player
    if (-not $evo.Available) { return [pscustomobject]@{ Ready = $false; Requirements = @() } }
    $rows = @(
        [pscustomobject]@{ Name='CHF'; Have=[int]$Game.Player.Money; Need=$evo.Cost }
        [pscustomobject]@{ Name='Stufe'; Have=[int]$Game.Level; Need=$evo.MinimumLevel }
        [pscustomobject]@{ Name='Ruf'; Have=[int]$Game.Reputation; Need=$evo.MinimumReputation }
        [pscustomobject]@{ Name='Ziele'; Have=@($Game.VisitedStations | Where-Object { $_ } | Sort-Object -Unique).Count; Need=$evo.MinimumStations }
        [pscustomobject]@{ Name='Bosse'; Have=@($Game.Economy.DefeatedBossRegions | Where-Object { $_ } | Sort-Object -Unique).Count; Need=$evo.MinimumBosses }
    )
    [pscustomobject]@{ Ready=(@($rows | Where-Object { $_.Have -lt $_.Need }).Count -eq 0); Requirements=$rows }
}
function Format-EvolutionRequirements($Game) {
    $progress = Get-EvolutionProgress $Game
    ($progress.Requirements | ForEach-Object { '{0} {1}/{2}' -f $_.Name,$_.Have,$_.Need }) -join ' · '
}
function Get-CareerRouteKey($Game) {
    $stops = @($Game.Route.JourneyStops)
    if ($stops.Count -lt 2) { return 'Teststrecke' }
    # beide Richtungen teilen den Wiederholungszähler.
    (@($stops[0].Name,$stops[-1].Name) | Sort-Object) -join ' ↔ '
}
function Get-CareerDestination($Game) {
    $stops = @($Game.Route.JourneyStops)
    if ($stops.Count -ge 2) { return [string]$stops[-1].Name }
    return ''
}
function Complete-CareerJourney($Game) {
    $destination = Get-CareerDestination $Game
    $key = Get-CareerRouteKey $Game
    $existing = $Game.CompletedRoutes.PSObject.Properties[$key]
    if ($null -eq $existing) {
        $Game.CompletedRoutes | Add-Member -NotePropertyName $key -NotePropertyValue 1
    } else { $existing.Value = [int]$existing.Value + 1 }
    if ($destination) {
        if ($destination -notin @($Game.VisitedStations)) { $Game.VisitedStations = @($Game.VisitedStations) + $destination }
        $Game.CurrentStation = $destination
        $Game.RouteCompleted = $true
    }
}
