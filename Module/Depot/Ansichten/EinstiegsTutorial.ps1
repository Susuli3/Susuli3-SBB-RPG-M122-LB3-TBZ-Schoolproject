#requires -Version 7.6
# Einmalige Einführung für die erste Fahrt.

# Kurze Einführung nur beim ersten Start. Überspringen ist möglich;
# Details bleiben immer über [H] abrufbar.
function Show-FirstJourneyGuide($Game) {
    Clear-ScreenSafe
    Show-Section (Get-GameText 'DepotHub.WillkommenBeiSbbJrpg')
    Write-GameMessage (Get-GameText 'DepotHub.DuSteuerstEinenZugGegenAndereZuge')
    Write-GameMessage (Get-GameText 'DepotHub.ZielGewinneDeineErsteFahrtDanachKannst')
    Write-GameMessage ''
    Show-MenuOption '1' (Get-GameText 'DepotHub.KurzeEinfuhrung3Schritte')
    Show-MenuOption '0' (Get-GameText 'DepotHub.DirektLosspielen')
    $answer = Read-Choice (Get-GameText 'DepotHub.Start')
    if ($answer -eq '1') {
        $tutorialIndex = 0
        while ($tutorialIndex -lt $script:TutorialDefinition.Schritte.Count) {
            $tutorialStep = $script:TutorialDefinition.Schritte[$tutorialIndex]
            Clear-ScreenSafe
            $projectRoot = Join-Path $PSScriptRoot '../../..'
            $tutorialText = Get-Content -LiteralPath (Join-Path $projectRoot $tutorialStep.Datei) -Raw -Encoding utf8
            # Der Seitentitel steht bereits in der Kopfzeile.
            $tutorialBody = ($tutorialText -split '\r?\n',2)[1]
            $tutorialOptions = [ordered]@{ '1' = (Get-GameText 'Visual.TutorialWeiter') }
            if ($tutorialIndex -gt 0) { $tutorialOptions['0'] = Get-GameText 'Visual.TutorialZurueck' }
            $tutorialOptions['H'] = Get-GameText 'Hauptmenue.Spielhandbuch'
            $tutorialOptions['Q'] = Get-GameText 'Visual.TutorialUeberspringen'
            Show-JrpgScreen 'Einstieg' @{
                Title = Get-GameText $tutorialStep.Titel
                Player = $Game.Player
                Body = $tutorialBody
                Options = @(foreach ($key in $tutorialOptions.Keys) {
                    [pscustomobject]@{ Key = $key; Label = $tutorialOptions[$key] }
                })
            }
            $tutorialChoice = Read-Choice (Get-GameText 'DepotHub.Start')
            switch ($tutorialChoice) {
                '1' { $tutorialIndex++ }
                '0' {
                    if ($tutorialIndex -eq 0) { $tutorialIndex = $script:TutorialDefinition.Schritte.Count }
                    else { $tutorialIndex-- }
                }
                'H' { Show-GameHelp 'Start' }
                'Q' { $tutorialIndex = $script:TutorialDefinition.Schritte.Count }
            }
        }
    }
    $Game.TutorialSeen = $true
    Save-Game $Game
}
