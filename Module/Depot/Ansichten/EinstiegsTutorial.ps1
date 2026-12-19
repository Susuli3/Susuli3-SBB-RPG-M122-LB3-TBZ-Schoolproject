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
        foreach ($tutorialStep in $script:TutorialDefinition.Schritte) {
            Clear-ScreenSafe
            Show-Section (Get-GameText $tutorialStep.Titel)
            foreach ($paragraphKey in $tutorialStep.Text) {
                Say (Get-GameText $paragraphKey)
            }
            Pause-Info
        }
    }
    $Game.TutorialSeen = $true
    Save-Game $Game
}
