#requires -Version 7.6
# Dieselben Anzeigefunktionen wie Main, ohne Speichern und ohne Kampfaktionen.
function Run-VisualDemo {
    $previewGame = New-Game (Get-OfflineRoute)
    $previewTrain = $previewGame.Player
    while ($true) {
        Clear-ScreenSafe
        Show-Section 'NATIVE PS7 – ANZEIGEVORSCHAU'
        Show-DepotTrainSummary $previewTrain
        Show-MenuOption '1' 'Angriffsbewegung'
        Show-MenuOption '4' 'Heilungsrückmeldung'
        Show-MenuOption '6' 'Verteidigung'
        Show-MenuOption 'D' 'Entgleisungsdarstellung umschalten (nur Vorschau)'
        Show-MenuOption 'W' 'Weltkarte · Fahrtverlauf ab Olten'
        Show-MenuOption '0' 'Vorschau schliessen'
        $choice = Read-Choice 'Vorschau'
        switch ($choice) {
            '1' { Show-TrainActionAnimation $previewTrain -Action '1'; Show-HealthTransition 'Gegner' 100 74 100; Wait-GameConfirmation }
            '4' { Show-TrainActionAnimation $previewTrain -Action '4'; Show-HealthTransition 'Dein Zug' 74 94 100; Wait-GameConfirmation }
            '6' { Show-TrainActionAnimation $previewTrain -Action '6'; Wait-GameConfirmation }
            'D' { if (@($previewTrain.Wagons).Count -gt 0) { $previewTrain.Wagons[0].Derailed = -not $previewTrain.Wagons[0].Derailed } }
            'W' {
                # Nur die Halteuhr laufen lassen. Start-Battle würde den
                # Vorschauzustand speichern und gehört deshalb nicht hierher.
                $network = Get-WorldMapNetwork
                $route = New-WorldMapJourney $network 'ZH' 'GE' @('Mittelland')
                $journey = New-BattleJourney $route
                $sample = [pscustomobject]@{
                    Route = $route
                    Battle = [pscustomobject]@{ Turn = 1; Journey = $journey }
                }
                $untilDeparture = $journey.TurnsToNextStop + 1
                for ($i = 0; $i -lt $untilDeparture; $i++) {
                    [void](Update-JourneyTurn $sample)
                    $sample.Battle.Turn++
                }
                Show-WorldMapProgress $sample $network @('Mittelland')
            }
            '0' { return }
            'Q' { return }
        }
    }
}
