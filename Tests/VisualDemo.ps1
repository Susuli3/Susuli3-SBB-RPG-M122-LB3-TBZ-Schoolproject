#requires -Version 7.6
# Dieselben Anzeigefunktionen wie Main, ohne Speichern und ohne Kampfaktionen.
function Run-VisualDemo {
    $previewGame = New-Game (Offline-Route)
    $previewTrain = $previewGame.Player
    while ($true) {
        Clear-ScreenSafe
        Show-Section 'NATIVE PS7 – ANZEIGEVORSCHAU'
        Show-DepotTrainSummary $previewTrain
        Show-MenuOption '1' 'Angriffsbewegung'
        Show-MenuOption '4' 'Heilungsrückmeldung'
        Show-MenuOption '6' 'Verteidigung'
        Show-MenuOption 'D' 'Entgleisungsdarstellung umschalten (nur Vorschau)'
        Show-MenuOption '0' 'Vorschau schliessen'
        $choice = Read-Choice 'Vorschau'
        switch ($choice) {
            '1' { Show-TrainActionAnimation $previewTrain -Action '1'; Show-HealthTransition 'Gegner' 100 74 100; Pause-Info }
            '4' { Show-TrainActionAnimation $previewTrain -Action '4'; Show-HealthTransition 'Dein Zug' 74 94 100; Pause-Info }
            '6' { Show-TrainActionAnimation $previewTrain -Action '6'; Pause-Info }
            'D' { if (@($previewTrain.Wagons).Count -gt 0) { $previewTrain.Wagons[0].Derailed = -not $previewTrain.Wagons[0].Derailed } }
            '0' { return }
            'Q' { return }
        }
    }
}
