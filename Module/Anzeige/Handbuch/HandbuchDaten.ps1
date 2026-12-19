#requires -Version 7.6
# Lädt und prüft die Handbuchstruktur und ihre deutsche Textressource.

function Import-GameGuideData {
    param([string]$Directory)

    $structure = Import-JrpgStaticData (Join-Path $Directory 'Struktur.json')
    $translations = Import-JrpgStaticData (Join-Path $Directory 'de-CH.json')
    $combinedNodes = [ordered]@{}

    foreach ($nodeIdentifier in $structure.Knoten.Keys) {
        if (-not $translations.Knoten.Contains($nodeIdentifier)) {
            throw "Handbuchtext fehlt: $nodeIdentifier"
        }
        $nodeTranslation = $translations.Knoten[$nodeIdentifier]
        $combinedNodes[$nodeIdentifier] = [ordered]@{
            Titel = $nodeTranslation.Titel
            Abschnitte = $nodeTranslation.Abschnitte
            Kinder = $structure.Knoten[$nodeIdentifier].Kinder
        }
    }
    foreach ($nodeIdentifier in $translations.Knoten.Keys) {
        if (-not $structure.Knoten.Contains($nodeIdentifier)) {
            throw "Handbuchstruktur fehlt: $nodeIdentifier"
        }
    }

    # Pfade statt nur IDs prüfen: geteilte Knoten dürfen mehrere Eltern haben.
    $pendingPaths = [System.Collections.Generic.Queue[string]]::new()
    $reachableNodes = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $pendingPaths.Enqueue('Bibliothek')
    while ($pendingPaths.Count -gt 0) {
        $currentPath = $pendingPaths.Dequeue()
        $pathSegments = $currentPath.Split('/')
        $currentIdentifier = $pathSegments[-1]
        if (-not $structure.Knoten.Contains($currentIdentifier)) {
            throw "Unbekannter Handbuchknoten: $currentPath"
        }
        [void]$reachableNodes.Add($currentIdentifier)
        foreach ($childIdentifier in $structure.Knoten[$currentIdentifier].Kinder) {
            if ($childIdentifier -cin $pathSegments) {
                throw "Zyklus im Handbuch: $currentPath/$childIdentifier"
            }
            $pendingPaths.Enqueue("$currentPath/$childIdentifier")
        }
    }
    if ($reachableNodes.Count -ne $structure.Knoten.Count) {
        throw 'Mindestens ein Handbuchknoten ist nicht erreichbar.'
    }

    foreach ($contextIdentifier in $structure.Kontexte.Keys) {
        $contextPath = $structure.Kontexte[$contextIdentifier]
        $pathSegments = $contextPath.Split('/')
        for ($segmentIndex = 1; $segmentIndex -lt $pathSegments.Count; $segmentIndex++) {
            $parentIdentifier = $pathSegments[$segmentIndex - 1]
            $childIdentifier = $pathSegments[$segmentIndex]
            if (-not $structure.Knoten.Contains($parentIdentifier) -or
                $childIdentifier -cnotin $structure.Knoten[$parentIdentifier].Kinder) {
                throw "Ungültiger Handbuchkontext: $contextIdentifier ($contextPath)"
            }
        }
    }

    return @{
        Knoten = $combinedNodes
        Kontexte = $structure.Kontexte
        Navigation = $translations.Navigation
    }
}

# Daten werden einmal pro Anzeige-Modul geladen; keine Spielzustände speichern.
$script:GameGuideData = Import-GameGuideData -Directory $PSScriptRoot

function Get-GameGuideText([string]$Key) {
    if (-not $script:GameGuideData.Navigation.Contains($Key)) {
        throw "Fehlender Handbuchtext: $Key"
    }
    return [string]$script:GameGuideData.Navigation[$Key]
}
