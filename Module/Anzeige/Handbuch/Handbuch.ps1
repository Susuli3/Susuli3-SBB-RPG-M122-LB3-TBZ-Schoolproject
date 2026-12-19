#requires -Version 7.6
# Rendert das Spielhandbuch und verarbeitet Menüeingaben.

# Der Kontext wählt einen Pfad im Kapitelbaum; Schliessen kehrt zum aufrufenden Bildschirm zurück, nicht zum Hauptmenü.
function Show-GameHelp([string]$Topic = 'Start') {
    $path = Get-GameGuideStartPath $Topic
    $guideNodes = $script:GameGuideData.Knoten
    $pageIndex = 0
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
        $readingLines = @(Format-JrpgMarkdownLines $currentNode.Markdown)
        $pageSize = [Math]::Max(4,(Get-DisplayHeight) - 17)
        $pageCount = [Math]::Max(1,[int][Math]::Ceiling($readingLines.Count / [double]$pageSize))
        $pageIndex = [Math]::Min($pageIndex,$pageCount - 1)
        $firstLine = $pageIndex * $pageSize
        $lastLine = [Math]::Min($readingLines.Count - 1,$firstLine + $pageSize - 1)
        if ($lastLine -ge $firstLine) {
            for ($lineIndex = $firstLine; $lineIndex -le $lastLine; $lineIndex++) { Write-GameMessage $readingLines[$lineIndex] }
        }
        if ($pageCount -gt 1) {
            Show-CenteredLine ("Seite {0}/{1}  |  Bild auf / Bild ab" -f ($pageIndex + 1),$pageCount)
            if ($pageIndex -gt 0) { Show-MenuOption 'PAGEUP' 'Vorherige Seite' }
            if ($pageIndex -lt $pageCount - 1) { Show-MenuOption 'PAGEDOWN' 'Nächste Seite' }
        }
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
        $chapterChoice = Read-Choice -Prompt (Get-GameGuideText 'KapitelNavigation') -AllowPaging
        if ($chapterChoice -eq 'PAGEUP') { $pageIndex = [Math]::Max(0,$pageIndex - 1); continue }
        if ($chapterChoice -eq 'PAGEDOWN') { $pageIndex = [Math]::Min($pageCount - 1,$pageIndex + 1); continue }
        $newPath = Get-GameGuideNextPath -Path $path -Choice $chapterChoice
        if ($newPath -ne $path) { $pageIndex = 0 }
        $path = $newPath
    }
}
