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
