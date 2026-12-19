#requires -Version 7.6
# Serviceauswahl im Depot; Regeln bleiben in DepotService.ps1.

function Service-Loop($Game) {
    while ($true) {
        Clear-ScreenSafe
        Show-Section (Get-GameText 'DepotHub.DepotServiceGratis')
        Say (Get-GameText 'DepotHub.NachEinerNiederlageDenKomplettservice1Wahlen')
        Show-DepotTrainSummary $Game.Player
        Say ''
        Show-MenuOption '1' (Get-GameText 'DepotHub.KomplettserviceWagenPassagiereUndEnergie')
        Show-MenuOption '2' (Get-GameText 'DepotHub.WagenReparierenUndWiederAnhangen')
        Show-MenuOption '3' (Get-GameText 'DepotHub.PassagiereAufStandardbelegungAuffullen')
        Show-MenuOption '4' (Get-GameText 'DepotHub.EnergieAuffullen')
        Show-MenuOption '0' (Get-GameText 'DepotHub.ZuruckZumDepot')
        Say ''
        $choice = Read-Choice (Get-GameText 'DepotHub.Service')
        $message = ''
        switch ($choice) {
            '1' { $message = Repair-TrainAtDepot $Game }
            '2' { $message = Repair-WagonsAtDepot $Game }
            '3' { $message = Refill-PassengersAtDepot $Game }
            '4' { $message = Refill-EnergyAtDepot $Game }
            '0' { return }
            default { Say (Get-GameText 'DepotHub.UngultigeEingabe'); Pause-Info }
        }
        if ($message) {
            Say $message
            Add-GameLog $Game $message
            Save-Game $Game
            Pause-Info
        }
    }
}

