#requires -Version 7.6
# Pfadbasierte Navigation ohne Konsoleneingabe oder Spielzustand.

# Handbuch: Knoten werden über stabile IDs verknüpft. Der vollständige Pfad
# bestimmt den Elternknoten, auch wenn ein Kapitel in mehreren Büchern vorkommt.
function Get-GameGuideChapters {
    foreach ($nodeIdentifier in $script:GameGuideData.Knoten.Keys) {
        $currentNode = $script:GameGuideData.Knoten[$nodeIdentifier]
        if (@($currentNode.Abschnitte).Count -gt 0) {
            [pscustomobject]@{ Id = [string]$nodeIdentifier; Titel = [string]$currentNode.Titel; Abschnitte = @($currentNode.Abschnitte) }
        }
    }
}

function Get-GameGuideNode([string]$Path) {
    $guideNodes = $script:GameGuideData.Knoten
    $pathSegments = $Path.Split('/')
    if ($pathSegments[0] -cne 'Bibliothek') { throw "Ungültiger Handbuchpfad: $Path" }
    $currentNode = $guideNodes['Bibliothek']
    for ($segmentIndex = 1; $segmentIndex -lt $pathSegments.Count; $segmentIndex++) {
        $nodeIdentifier = $pathSegments[$segmentIndex]
        if ($nodeIdentifier -cnotin $currentNode.Kinder -or -not $guideNodes.Contains($nodeIdentifier)) {
            throw "Ungültiger Handbuchpfad: $Path"
        }
        $currentNode = $guideNodes[$nodeIdentifier]
    }
    return $currentNode
}

# Der Kontext legt den Einstieg fest; die Bibliothek bleibt der gemeinsame Navigationsbaum.
function Get-GameGuideStartPath([string]$Topic) {
    $contextPaths = $script:GameGuideData.Kontexte
    if (-not $contextPaths.Contains($Topic)) { return 'Bibliothek' }
    return [string]$contextPaths[$Topic]
}

# Leerer Pfad bedeutet: Handbuch schliessen. 0 geht genau einen Knoten zurück.
# H bleibt als Abkürzung zur Bibliothek erhalten; Q schliesst aus jeder Tiefe.
# Navigation ist eine reine Pfadänderung; geteilte Kapitel behalten deshalb ihren jeweiligen Elternpfad.
function Get-GameGuideNextPath([string]$Path, [string]$Choice) {
    if ($Choice -eq 'Q') { return '' }
    if ($Choice -eq 'H') { return 'Bibliothek' }
    if ($Choice -eq '0' -or $Choice -eq '') {
        $separatorIndex = $Path.LastIndexOf('/')
        if ($separatorIndex -lt 0) { return '' }
        return $Path.Substring(0, $separatorIndex)
    }
    $currentNode = Get-GameGuideNode $Path
    $chapterNumber = 0
    if ([int]::TryParse($Choice, [ref]$chapterNumber) -and $chapterNumber -ge 1 -and $chapterNumber -le @($currentNode.Kinder).Count) {
        return ($Path + '/' + $currentNode.Kinder[$chapterNumber - 1])
    }
    return $Path
}
