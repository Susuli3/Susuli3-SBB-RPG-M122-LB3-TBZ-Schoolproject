#requires -Version 7.6
function Run-HandbookTests {
    Show-Subsection 'SPRACHE UND SPIELHANDBUCH'
    $path = Join-Path $PSScriptRoot '../Module/Anzeige/Sprache/de-CH.json'
    $schema = [System.IO.Path]::ChangeExtension($path, '.schema.json')
    Assert-True (Test-Json -Path $path -SchemaFile $schema -ErrorAction Stop) 'Sprachdatei entspricht dem JSON-Schema'
    $chapters = @(Get-GameGuideChapters)
    Assert-True ($chapters.Count -ge 11) 'Spielhandbuch enthält alle aktuellen Themen'
    Assert-True (@($chapters.Id | Select-Object -Unique).Count -eq $chapters.Count) 'Kapitel-IDs sind eindeutig'
    foreach ($context in @('Depot','Shop','Builder','Kampf','Fahrten')) {
        Assert-True ($context -in $chapters.Id) ('Kontextkapitel vorhanden: ' + $context)
    }
    # Interne Navigationsfunktion im Modul-Scope testen, ohne Tastatureingaben.
    $anzeige = Get-Module Anzeige | Select-Object -First 1
    $navigation = & $anzeige {
        $count = @(Get-GameGuideChapters).Count
        $shopIndex = 0
        $chapters = @(Get-GameGuideChapters)
        for ($index = 0; $index -lt $count; $index++) {
            if ($chapters[$index].Id -eq 'Shop') { $shopIndex = $index; break }
        }
        $overview = Get-GameGuideNextIndex $shopIndex '0' $count
        $firstChapter = Get-GameGuideNextIndex $overview '1' $count
        $overviewAgain = Get-GameGuideNextIndex $firstChapter '0' $count
        [pscustomobject]@{
            ShopBack = $overview
            SelectChapter = $firstChapter
            ChapterBack = $overviewAgain
            Exit = (Get-GameGuideNextIndex $overviewAgain '0' $count)
            EnterBack = (Get-GameGuideNextIndex $shopIndex '' $count)
            EnterExit = (Get-GameGuideNextIndex -1 '' $count)
            LegacyHelp = (Get-GameGuideNextIndex $shopIndex 'H' $count)
            InvalidChapter = (Get-GameGuideNextIndex -1 '9999' $count)
            InvalidChoice = (Get-GameGuideNextIndex $shopIndex 'X' $count)
            ShopIndex = $shopIndex
        }
    }
    Assert-True ($navigation.ShopBack -eq -1) 'Kontextkapitel: 0 führt zum Inhaltsverzeichnis'
    Assert-True ($navigation.SelectChapter -eq 0) 'Inhaltsverzeichnis: anderes Kapitel auswählen'
    Assert-True ($navigation.ChapterBack -eq -1) 'Kapitel: 0 geht eine Ebene zurück'
    Assert-True ($navigation.Exit -eq -2) 'Inhaltsverzeichnis: 0 kehrt zum Spiel zurück'
    Assert-True ($navigation.EnterBack -eq -1 -and $navigation.EnterExit -eq -2) 'ENTER folgt der gleichen Navigation'
    Assert-True ($navigation.LegacyHelp -eq -1) 'H bleibt als Abkürzung erhalten'
    Assert-True ($navigation.InvalidChapter -eq -1 -and $navigation.InvalidChoice -eq $navigation.ShopIndex) 'Ungültige Eingaben wechseln die Ansicht nicht'
    $catalog = ConvertFrom-Json (Get-Content -LiteralPath $path -Raw) -AsHashtable
    foreach ($group in $catalog.Keys) {
        foreach ($key in $catalog[$group].Keys) {
            if ($group -eq 'Handbuch' -and $key -eq 'Kapitel') { continue }
            $id = $group + '.' + $key
            Assert-True ((Get-GameText $id) -ceq $catalog[$group][$key]) ('Textschlüssel: ' + $id)
        }
    }
    Assert-True ((Get-WagonDefinition 'Second').Name -eq (Get-GameText 'DatenWagentypen.SecondName')) 'Wagentext aus zentraler Ressource'
    Assert-True ((Get-WagonDefinition 'Second').Price -eq 45) 'Lokalisierung verändert keine Preise'
}
