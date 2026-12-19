#requires -Version 7.6
# Rendert das Spielhandbuch und verarbeitet Menüeingaben.

function Show-GameHelp([string]$Topic = 'Start') {
    $path = Get-GameGuideStartPath $Topic
    $guideNodes = $script:GameGuideData.Knoten
    while ($path -ne '') {
        $currentNode = Get-GameGuideNode $path
        Clear-ScreenSafe
        Show-Section $guideNodes['Bibliothek'].Titel
        if ($path -eq 'Bibliothek') {
            Write-GameMessage (Get-GameGuideText 'Einleitung')
        }
        else {
            $pathTitles = foreach ($nodeIdentifier in $path.Split('/')) { $guideNodes[$nodeIdentifier].Titel }
            $breadcrumb = (Get-GameGuideText 'Pfad') -f ($pathTitles -join ' > ')
            foreach ($displayLine in @(Split-DisplayText -Text $breadcrumb -Width ([Math]::Max(10, (Get-DisplayWidth) - 4)))) { Write-GameMessage ('    ' + $displayLine) }
            Show-Subsection $currentNode.Titel
        }
        Show-JrpgMarkdownText -Markdown $currentNode.Markdown
        $chapterOptions = [ordered]@{}
        for ($childIndex = 0; $childIndex -lt @($currentNode.Kinder).Count; $childIndex++) {
            $chapterOptions[[string]($childIndex + 1)] = $guideNodes[$currentNode.Kinder[$childIndex]].Titel
        }
        if ($chapterOptions.Count -gt 0) { Show-MenuGrid $chapterOptions }
        Write-GameMessage ''
        if ($path -ne 'Bibliothek') {
            Show-MenuOption '0' (Get-GameGuideText 'Zurueck')
            Show-MenuOption 'Q' (Get-GameGuideText 'Schliessen')
        }
        else {
            Show-MenuOption '0' (Get-GameGuideText 'Schliessen')
        }
        $path = Get-GameGuideNextPath -Path $path -Choice (Read-Choice (Get-GameGuideText 'KapitelNavigation'))
    }
}
