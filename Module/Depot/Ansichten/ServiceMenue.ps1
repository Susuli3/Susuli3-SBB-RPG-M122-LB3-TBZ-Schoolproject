#requires -Version 7.6
# Serviceauswahl im Depot; Regeln bleiben in DepotService.ps1.

# Serviceaktionen sind ausdrückliche Entscheidungen; Öffnen der Ansicht allein verändert weder HP noch Passagiere.
function Start-ServiceLoop($Game) {
    while ($true) {
        Clear-ScreenSafe
        Show-SceneHeader (Get-GameText 'DepotHub.DepotServiceGratis') 'Service'
        Write-GameMessage (Get-GameText 'DepotHub.NachEinerNiederlageDenKomplettservice1Wahlen')
        Show-DepotTrainSummary $Game.Player
        Write-GameMessage ''
        Show-MenuOption '1' (Get-GameText 'DepotHub.KomplettserviceWagenPassagiereUndEnergie')
        Show-MenuOption '2' (Get-GameText 'DepotHub.WagenReparierenUndWiederAnhangen')
        Show-MenuOption '3' (Get-GameText 'DepotHub.PassagiereAufStandardbelegungAuffullen')
        Show-MenuOption '0' (Get-GameText 'DepotHub.ZuruckZumDepot')
        Write-GameMessage ''
        $choice = Read-Choice (Get-GameText 'DepotHub.Service')
        $message = ''
        switch ($choice) {
            '1' { $message = Repair-TrainAtDepot $Game }
            '2' { $message = Repair-WagonsAtDepot $Game }
            '3' { $message = Refill-PassengersAtDepot $Game }
            '0' { return }
            default { Write-GameMessage (Get-GameText 'DepotHub.UngultigeEingabe'); Wait-GameConfirmation }
        }
        if ($message) {
            Write-GameMessage $message
            Add-GameLog $Game $message
            Save-Game $Game
            Wait-GameConfirmation
        }
    }
}

