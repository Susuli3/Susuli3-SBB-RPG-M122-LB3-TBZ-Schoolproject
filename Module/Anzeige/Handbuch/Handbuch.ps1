#requires -Version 7.6
# Rendert das Spielhandbuch und verarbeitet Menüeingaben.

function Show-GameHelp([string]$Topic = 'Start') {
    $path = Get-GameGuideStartPath $Topic
    $guideNodes = $script:GameGuideData.Knoten
    while ($path -ne '') {
        $currentNode = Get-GameGuideNode $path
        Clear-ScreenSafe
        Show-Section (Get-GameGuideText 'Titel')
        if ($path -eq 'Bibliothek') {
            Say (Get-GameGuideText 'Einleitung')
        }
        else {
            $pathTitles = foreach ($nodeIdentifier in $path.Split('/')) { $guideNodes[$nodeIdentifier].Titel }
            $breadcrumb = (Get-GameGuideText 'Pfad') -f ($pathTitles -join ' > ')
            foreach ($displayLine in @(Split-DisplayText -Text $breadcrumb -Width ([Math]::Max(10, (Get-DisplayWidth) - 4)))) { Say ('    ' + $displayLine) }
            Show-Subsection $currentNode.Titel
        }
        foreach ($sectionParagraph in $currentNode.Abschnitte) {
            foreach ($displayLine in @(Split-DisplayText -Text ([string]$sectionParagraph) -Width ([Math]::Max(10, (Get-DisplayWidth) - 4)))) { Say ('    ' + $displayLine) }
            Say ''
        }
        for ($childIndex = 0; $childIndex -lt @($currentNode.Kinder).Count; $childIndex++) {
            Show-MenuOption ([string]($childIndex + 1)) $guideNodes[$currentNode.Kinder[$childIndex]].Titel
        }
        Say ''
        if ($path -ne 'Bibliothek') { Show-MenuOption '0' (Get-GameGuideText 'Zurueck') }
        else { Show-MenuOption '0' (Get-GameGuideText 'Schliessen') }
        Show-MenuOption 'Q' (Get-GameGuideText 'Schliessen')
        $path = Get-GameGuideNextPath -Path $path -Choice (Read-Choice (Get-GameGuideText 'KapitelNavigation'))
    }
}
