#requires -Version 7.6
function Run-HandbookTests {
    Show-Subsection 'SPRACHE UND SPIELHANDBUCH'
    $path = Join-Path $PSScriptRoot '../Module/Anzeige/Sprache/de-CH.json'
    $schema = [System.IO.Path]::ChangeExtension($path, '.schema.json')
    Assert-True (Test-Json -Path $path -SchemaFile $schema -ErrorAction Stop) 'Sprachdatei entspricht dem JSON-Schema'
    $chapters = @(Get-GameGuideChapters)
    Assert-True ($chapters.Count -ge 11) 'Spielhandbuch enthält alle aktuellen Themen'
    Assert-True (@($chapters.Id | Select-Object -Unique).Count -eq $chapters.Count) 'Text-IDs sind eindeutig'
    $catalog = ConvertFrom-Json (Get-Content -LiteralPath $path -Raw) -AsHashtable
    $handbookDirectory = Join-Path $PSScriptRoot '../Module/Anzeige/Handbuch'
    foreach ($fileName in @('Struktur.json', 'de-CH.json')) {
        $filePath = Join-Path $handbookDirectory $fileName
        $schemaPath = [System.IO.Path]::ChangeExtension($filePath, '.schema.json')
        Assert-True (Test-Json -Path $filePath -SchemaFile $schemaPath -ErrorAction Stop) ('Handbuchschema: ' + $fileName)
    }
    $structure = ConvertFrom-Json (Get-Content -LiteralPath (Join-Path $handbookDirectory 'Struktur.json') -Raw) -AsHashtable
    $translations = ConvertFrom-Json (Get-Content -LiteralPath (Join-Path $handbookDirectory 'de-CH.json') -Raw) -AsHashtable
    Assert-True (-not $catalog.Contains('Handbuch')) 'Sprachdatei enthält keine Handbuchstruktur mehr'
    Assert-True ($structure.Knoten.Count -eq $translations.Knoten.Count) 'Struktur und Texte besitzen gleich viele Knoten'
    foreach ($nodeIdentifier in $structure.Knoten.Keys) {
        Assert-True ($translations.Knoten.Contains($nodeIdentifier)) ('Handbuchtext vorhanden: ' + $nodeIdentifier)
    }
    $nodes = $structure.Knoten
    # Prüft auch geteilte Kapitel aus jedem Elternpfad. Keine Zyklen zulassen.
    $pending = [System.Collections.Generic.Queue[string]]::new()
    $pending.Enqueue('Bibliothek')
    $visited = [System.Collections.Generic.HashSet[string]]::new()
    while ($pending.Count -gt 0) {
        $current = $pending.Dequeue()
        $parts = $current.Split('/')
        $id = $parts[-1]
        Assert-True ($nodes.Contains($id)) ('Knoten vorhanden: ' + $current)
        if (-not $nodes.Contains($id)) { throw ('Fehlender Knoten: ' + $id) }
        [void]$visited.Add($id)
        foreach ($child in $nodes[$id].Kinder) {
            Assert-True ($child -cnotin $parts) ('Kein Zyklus: ' + $current + '/' + $child)
            if ($child -cin $parts) { throw ('Zyklus im Handbuch: ' + $child) }
            $pending.Enqueue($current + '/' + $child)
        }
    }
    Assert-True ($visited.Count -eq $nodes.Count) 'Alle Knoten sind erreichbar'
    $anzeige = Get-Module Anzeige | Select-Object -First 1
    $navigation = & $anzeige {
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
    Assert-True ($navigation.CloseSub -eq '' -and $navigation.CloseBook -eq '' -and $navigation.CloseRoot -eq '') 'Handbuch aus verschiedenen Tiefen schliessen'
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

    foreach ($group in $catalog.Keys) {
        foreach ($key in $catalog[$group].Keys) {
            if ($catalog[$group][$key] -isnot [string]) { continue }
            $id = $group + '.' + $key
            Assert-True ((Get-GameText $id) -ceq $catalog[$group][$key]) ('Textschlüssel: ' + $id)
        }
    }
    Assert-True ((Get-WagonDefinition 'Second').Name -eq (Get-GameText 'DatenWagentypen.SecondName')) 'Wagentext aus zentraler Ressource'
    Assert-True ((Get-WagonDefinition 'Second').Price -eq 45) 'Lokalisierung verändert keine Preise'
}
