#requires -Version 7.6
# Dieselbe Zeitachse für Fahrplanvorschau und Kampf, ohne Modulzyklus.
# Gibt je Zwischen- und Zielhalt die Ankunftsrunde zurück.
function Get-CompressedJourneySchedule($Route) {
    $stops = @($Route.JourneyStops)
    if ($stops.Count -lt 2 -or $Route.BattleTravelTurns -le 0) { return }
    $total = [double](($stops | Measure-Object TurnsFromPrevious -Sum).Sum + $stops.Count - 2)
    $elapsed = 0
    @(for ($i=1;$i -lt $stops.Count;$i++) {
        $elapsed += [Math]::Max(1,[int]$stops[$i].TurnsFromPrevious)
        if ($i -gt 1) { $elapsed++ }
        [int][Math]::Max(1,[Math]::Ceiling($elapsed * $Route.BattleTravelTurns / [Math]::Max(1,$total)))
    })
}
