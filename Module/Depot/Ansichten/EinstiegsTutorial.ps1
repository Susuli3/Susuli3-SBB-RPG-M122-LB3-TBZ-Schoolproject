#requires -Version 7.6
# Einmalige Einführung für die erste Fahrt.

# Kurze Einführung nur beim ersten Start. Überspringen ist möglich;
# Details bleiben immer über [H] abrufbar.
function Show-FirstJourneyGuide($Game) {
    Clear-ScreenSafe
    Show-Section (Get-GameText 'DepotHub.WillkommenBeiSbbJrpg')
    Say (Get-GameText 'DepotHub.DuSteuerstEinenZugGegenAndereZuge')
    Say (Get-GameText 'DepotHub.ZielGewinneDeineErsteFahrtDanachKannst')
    Say ''
    Show-MenuOption '1' (Get-GameText 'DepotHub.KurzeEinfuhrung3Schritte')
    Show-MenuOption '0' (Get-GameText 'DepotHub.DirektLosspielen')
    $answer = Read-Choice (Get-GameText 'DepotHub.Start')
    if ($answer -eq '1') {
        Clear-ScreenSafe
        Show-Section (Get-GameText 'DepotHub.Schritt13Depot')
        Say (Get-GameText 'DepotHub.DiesIstDeineBasisHierKannstDu')
        Say (Get-GameText 'DepotHub.FurDenErstenKampfBrauchstDuNoch')
        Pause-Info
        Clear-ScreenSafe
        Show-Section (Get-GameText 'DepotHub.Schritt23Kampf')
        Say (Get-GameText 'DepotHub.ImKampfSindAngriff1UndVerteidigung')
        Say (Get-GameText 'DepotHub.Essen4HeiltSofernVerfugbar')
        Say (Get-GameText 'DepotHub.WeitereAktionenFindestDuUnterA')
        Pause-Info
        Clear-ScreenSafe
        Show-Section (Get-GameText 'DepotHub.Schritt33Fortschritt')
        Say (Get-GameText 'DepotHub.SiegeBringenGeldUndXpShopwagenLanden')
        Say (Get-GameText 'DepotHub.ImZugBuilderMontierstDuGekaufteWagen')
        Say (Get-GameText 'DepotHub.0FuhrtZuruckHOffnetInVielen')
        Pause-Info
    }
    $Game.TutorialSeen = $true
    Save-Game $Game
}
