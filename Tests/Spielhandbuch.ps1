#requires -Version 7.6
function Run-HandbookTests {
    Show-Subsection 'SPRACHE UND SPIELHANDBUCH'
    $projectRoot = Split-Path -Parent $PSScriptRoot
    $languageDirectory = Join-Path $projectRoot 'Sprache/de-CH'
    $catalog = @{}
    $languageFiles = @(Get-ChildItem -LiteralPath $languageDirectory -File -Filter '*.json' |
        Where-Object { $_.Name -notlike '*.schema.json' })
    Assert-True ($languageFiles.Count -eq 7) 'Sieben getrennte Sprachressourcen'
    foreach ($languageFile in $languageFiles) {
        $schemaPath = [System.IO.Path]::ChangeExtension($languageFile.FullName, '.schema.json')
        Assert-True (Test-Json -Path $languageFile.FullName -SchemaFile $schemaPath -ErrorAction Stop) ('Sprachschema: ' + $languageFile.Name)
        $languageGroups = Get-Content -LiteralPath $languageFile.FullName -Raw | ConvertFrom-Json -AsHashtable -DateKind String
        foreach ($groupName in $languageGroups.Keys) {
            Assert-True (-not $catalog.ContainsKey($groupName)) ('Eindeutige Sprachkategorie: ' + $groupName)
            $catalog[$groupName] = $languageGroups[$groupName]
        }
    }
    $chapters = @(Get-GameGuideChapters)
    Assert-True ($chapters.Count -ge 11) 'Spielhandbuch enthält alle aktuellen Themen'
    Assert-True (@($chapters.Id | Select-Object -Unique).Count -eq $chapters.Count) 'Text-IDs sind eindeutig'
    $handbookDirectory = Join-Path $projectRoot 'Handbuch'
    foreach ($fileName in @('Struktur.json', 'Navigation.json')) {
        $filePath = Join-Path $handbookDirectory $fileName
        $schemaPath = [System.IO.Path]::ChangeExtension($filePath, '.schema.json')
        Assert-True (Test-Json -Path $filePath -SchemaFile $schemaPath -ErrorAction Stop) ('Handbuchschema: ' + $fileName)
    }
    $structure = ConvertFrom-Json (Get-Content -LiteralPath (Join-Path $handbookDirectory 'Struktur.json') -Raw) -AsHashtable
    $translations = @{
        Knoten = @{}
        Navigation = ConvertFrom-Json (Get-Content -LiteralPath (Join-Path $handbookDirectory 'Navigation.json') -Raw) -AsHashtable
    }
    Assert-True (-not $catalog.Contains('Handbuch')) 'Sprachdateien enthalten keine Handbuchstruktur'
    $chapterPaths = @($structure.Knoten.Values | ForEach-Object { $_.Datei })
    Assert-True (@($chapterPaths | Select-Object -Unique).Count -eq $chapterPaths.Count) 'Eine Datei je Handbuchknoten'
    foreach ($nodeIdentifier in $structure.Knoten.Keys) {
        $chapterPath = Join-Path $handbookDirectory $structure.Knoten[$nodeIdentifier].Datei
        Assert-True (Test-Path -LiteralPath $chapterPath -PathType Leaf) ('Markdown-Datei vorhanden: ' + $nodeIdentifier)
        $fileLines = @(Get-Content -LiteralPath $chapterPath -Encoding utf8)
        Assert-True ($fileLines[0] -match '^#\s+\S') ('Markdown-Titel vorhanden: ' + $nodeIdentifier)
        $bodyText = ($fileLines | Select-Object -Skip 1) -join "`n"
        $translations.Knoten[$nodeIdentifier] = @{
            Titel = $fileLines[0].Substring(2).Trim()
            Abschnitte = @($bodyText.Trim() -split '\n[ \t]*\n(?:[ \t]*\n)*' | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
        }
    }
    foreach ($introPage in @('Depot','Kampf','Fortschritt')) {
        Assert-True (Test-Path -LiteralPath (Join-Path $handbookDirectory "Einfuehrung/$introPage.md") -PathType Leaf) ('Einführungsseite: ' + $introPage)
    }
    $nodes = $structure.Knoten
    # Prüft auch geteilte Kapitel aus jedem Elternpfad. Keine Zyklen zulassen.
    $pendingPaths = [System.Collections.Generic.Queue[string]]::new()
    $pendingPaths.Enqueue('Bibliothek')
    $visitedNodes = [System.Collections.Generic.HashSet[string]]::new()
    while ($pendingPaths.Count -gt 0) {
        $currentPath = $pendingPaths.Dequeue()
        $pathSegments = $currentPath.Split('/')
        $nodeIdentifier = $pathSegments[-1]
        Assert-True ($nodes.Contains($nodeIdentifier)) ('Knoten vorhanden: ' + $currentPath)
        if (-not $nodes.Contains($nodeIdentifier)) { throw ('Fehlender Knoten: ' + $nodeIdentifier) }
        [void]$visitedNodes.Add($nodeIdentifier)
        foreach ($childIdentifier in $nodes[$nodeIdentifier].Kinder) {
            Assert-True ($childIdentifier -cnotin $pathSegments) ('Kein Zyklus: ' + $currentPath + '/' + $childIdentifier)
            if ($childIdentifier -cin $pathSegments) { throw ('Zyklus im Handbuch: ' + $childIdentifier) }
            $pendingPaths.Enqueue($currentPath + '/' + $childIdentifier)
        }
    }
    Assert-True ($visitedNodes.Count -eq $nodes.Count) 'Alle Knoten sind erreichbar'
    $displayModule = Get-Module Anzeige | Select-Object -First 1
    $navigation = & $displayModule {
        $fight = Get-GameGuideStartPath 'Kampf'
        $book = Get-GameGuideNextPath $fight '0'
        $root = Get-GameGuideNextPath $book '0'
        $sub = Get-GameGuideNextPath $fight '1'
        $fightLoss = 'Bibliothek/Kampfbuch/Niederlage'
        $depotLoss = 'Bibliothek/Depotbuch/Niederlage'
        $contextsValid = $true
        foreach ($context in $script:GameGuideData.Kontexte.Keys) {
            $entry = Get-GameGuideNode (Get-GameGuideStartPath $context)
            if (-not $entry.Titel) { $contextsValid = $false }
        }
        [pscustomobject]@{
            Fight = $fight
            Book = $book
            Root = $root
            Sub = $sub
            SubBack = Get-GameGuideNextPath $sub '0'
            CloseSub = Get-GameGuideNextPath $sub 'Q'
            CloseBook = Get-GameGuideNextPath $book 'Q'
            CloseRoot = Get-GameGuideNextPath $root '0'
            CloseRootShortcut = Get-GameGuideNextPath $root 'Q'
            Enter = Get-GameGuideNextPath $sub ''
            LegacyHelp = Get-GameGuideNextPath $sub 'H'
            Invalid = Get-GameGuideNextPath $sub '9999'
            Journey = Get-GameGuideStartPath 'Fahrten'
            Depot = Get-GameGuideStartPath 'Depot'
            Market = Get-GameGuideStartPath 'Markt'
            SharedContent = [object]::ReferenceEquals((Get-GameGuideNode $fightLoss), (Get-GameGuideNode $depotLoss))
            FightLossBack = Get-GameGuideNextPath $fightLoss '0'
            DepotLossBack = Get-GameGuideNextPath $depotLoss '0'
            ContextsValid = $contextsValid
        }
    }
    Assert-True ($navigation.Fight -eq 'Bibliothek/Kampfbuch/Kampf') 'Aktiver Kampf öffnet Kapitel'
    Assert-True ($navigation.Journey -eq 'Bibliothek/Kampfbuch') 'Fahrten öffnen Kampfbuch'
    Assert-True ($navigation.Depot -eq 'Bibliothek/Depotbuch') 'Depot öffnet Depotbuch'
    Assert-True ($navigation.Market -eq 'Bibliothek/Depotbuch/Markt') 'Markt öffnet passendes Kapitel'
    Assert-True ($navigation.Book -eq 'Bibliothek/Kampfbuch' -and $navigation.Root -eq 'Bibliothek') '0 geht jeweils einen Knoten zurück'
    Assert-True ($navigation.Sub -eq 'Bibliothek/Kampfbuch/Kampf/Grundaktionen' -and $navigation.SubBack -eq $navigation.Fight) 'Unterkapitel auswählen und zurückkehren'
    Assert-True ($navigation.CloseSub -eq '' -and $navigation.CloseBook -eq '' -and $navigation.CloseRoot -eq '' -and $navigation.CloseRootShortcut -eq '') 'Handbuch aus verschiedenen Tiefen schliessen'
    Assert-True ($navigation.Enter -eq $navigation.Fight -and $navigation.LegacyHelp -eq 'Bibliothek') 'ENTER und H behalten ihre Bedeutung'
    Assert-True ($navigation.Invalid -eq $navigation.Sub) 'Ungültige Auswahl ändert den Pfad nicht'
    Assert-True ($navigation.SharedContent) 'Niederlage verwendet dieselbe Textressource'
    Assert-True ($navigation.FightLossBack -eq $navigation.Book -and $navigation.DepotLossBack -eq $navigation.Depot) 'Geteiltes Kapitel kehrt zum richtigen Elternbuch zurück'
    Assert-True ($navigation.ContextsValid) 'Alle Kontextpfade sind gültig'
    $chapterTexts = @{}
    foreach ($chapter in $chapters) { $chapterTexts[$chapter.Id] = $chapter }
    foreach ($nodeIdentifier in $translations.Knoten.Keys) {
        $nodeTranslation = $translations.Knoten[$nodeIdentifier]
        if (@($nodeTranslation.Abschnitte).Count -eq 0) { continue }
        Assert-True ($chapterTexts.ContainsKey($nodeIdentifier)) ('Laufzeittext vorhanden: ' + $nodeIdentifier)
        Assert-True (($chapterTexts[$nodeIdentifier].Titel -ceq $nodeTranslation.Titel) -and
            (($chapterTexts[$nodeIdentifier].Abschnitte -join "`n") -ceq ($nodeTranslation.Abschnitte -join "`n"))) `
            ('Laufzeittext entspricht Handbuchdatei: ' + $nodeIdentifier)
    }
    Assert-True ((Get-GameText 'Handbuch.Titel') -ceq $translations.Navigation.Titel) 'Alter Textschlüssel bleibt kompatibel'

    foreach ($groupName in $catalog.Keys) {
        foreach ($textKey in $catalog[$groupName].Keys) {
            if ($catalog[$groupName][$textKey] -isnot [string]) { continue }
            $nodeIdentifier = $groupName + '.' + $textKey
            Assert-True ((Get-GameText $nodeIdentifier) -ceq $catalog[$groupName][$textKey]) ('Textschlüssel: ' + $nodeIdentifier)
        }
    }
    Assert-True ((Get-WagonDefinition 'Second').Name -eq (Get-GameText 'DatenWagentypen.SecondName')) 'Wagentext aus zentraler Ressource'
    Assert-True ((Get-WagonDefinition 'Second').Price -eq 65) 'Lokalisierung verändert keine Preise'
    $markdownHtmlSample = ConvertFrom-Markdown -InputObject '**Spielhandbuch**' -ErrorAction Stop
    $markdownTerminalSample = ConvertFrom-Markdown -InputObject '**Spielhandbuch**' -AsVT100EncodedString -ErrorAction Stop
    Assert-True ($markdownHtmlSample.Html -match '<strong>Spielhandbuch</strong>') 'PowerShell-Markdown erzeugt HTML'
    Assert-True ($markdownTerminalSample.VT100EncodedString -match 'Spielhandbuch') 'PowerShell-Markdown erzeugt Terminaltext'
    $depotModule = Get-Module Depot | Select-Object -First 1
    $catalogueValid = & $depotModule {
        $valid = $true
        foreach ($tutorialStep in $script:TutorialDefinition.Schritte) {
            if (-not (Get-GameText $tutorialStep.Titel)) { $valid = $false }
            foreach ($paragraphKey in $tutorialStep.Text) {
                if (-not (Get-GameText $paragraphKey)) { $valid = $false }
            }
        }
        foreach ($categoryKey in $script:ShopDefinition.Kategorien.Keys) {
            if (-not (Get-GameText $script:ShopDefinition.Kategorien[$categoryKey])) { $valid = $false }
        }
        foreach ($wagonType in $script:ShopDefinition.Wagen.Values) {
            if (-not (Get-GameText "Produkte.$wagonType")) { $valid = $false }
        }
        return $valid
    }
    Assert-True $catalogueValid 'Tutorial- und Shoptexte sind vollständig referenziert' 
}
