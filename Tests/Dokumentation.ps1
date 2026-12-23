#requires -Version 7.6
function Run-DocumentationTests {
    Show-Subsection 'DOKUMENTATION / WERKSTATTARCHIV / DETAILPIXEL'
    $projectRoot = Split-Path -Parent $PSScriptRoot
    $displayModule = Get-Module -Name Anzeige | Select-Object -First 1
    $result = & $displayModule {
        param($Root)
        $docsPath = Join-Path $Root 'Dokumentation'
        $htmlPath = Join-Path $docsPath 'CODE-GUIDE.html'
        $document = Read-ArchiveHtml $htmlPath
        # Kein eingebetteter CSS-/JS-Code: XML-Formatierung kann die Skriptoperatoren nicht mehr verändern.
        $scripts = @($document.SelectNodes('//script'))
        $styles = @($document.SelectNodes('//link[@rel="stylesheet"]'))
        $browserScript = Get-Content -LiteralPath (Join-Path $docsPath 'CODE-GUIDE.js') -Raw -Encoding utf8
        $browserStyle = Get-Content -LiteralPath (Join-Path $docsPath 'CODE-GUIDE.css') -Raw -Encoding utf8
        $separationCorrect = $scripts.Count -eq 1 -and
            $scripts[0].GetAttribute('src') -ceq 'CODE-GUIDE.js' -and
            [string]::IsNullOrWhiteSpace($scripts[0].InnerText) -and
            $styles.Count -eq 1 -and
            $styles[0].GetAttribute('href') -ceq 'CODE-GUIDE.css' -and
            $document.SelectNodes('//style').Count -eq 0 -and
            -not [string]::IsNullOrWhiteSpace($browserStyle)
        # Das echte JS prüfen, nicht den durch XML dekodierten Inhalt.
        $rawScriptCorrect = ($browserScript -notmatch '&(?:gt|lt|amp|quot|apos|#\d+|#x[0-9a-f]+);') -and
            $browserScript.Contains('=>') -and
            $browserScript.Contains("themeButton.addEventListener('click'") -and
            $browserScript.Contains("searchInput.addEventListener('input'")
        $records = @(Get-ArchiveTechnicalRecords $htmlPath)
        $project = @(Get-ArchiveMarkdownRecords (Join-Path $Root 'README.md'))
        $history = @(Get-ArchiveMarkdownRecords (Join-Path $Root 'CHANGELOG.md'))
        $badLinks = @(foreach ($link in $document.SelectNodes('//a[@href]')) {
            $target = $link.GetAttribute('href')
            if ($target.StartsWith('#')) {
                if ($target.Substring(1) -notin $records.Id) { $target }
            }
            elseif ($target -match '^https://') {
                # Externe Installationslinks offline nur auf gültige URI-Syntax prüfen.
                if (-not [Uri]::IsWellFormedUriString($target, [UriKind]::Absolute)) { $target }
            }
            elseif (-not (Test-Path -LiteralPath (Join-Path $docsPath $target) -PathType Leaf)) { $target }
        })
        $shortcut = [ConsoleKeyInfo]::new([char]0,[ConsoleKey]::F3,$true,$true,$false)
        $unsafe = [ConsoleKeyInfo]::new([char]0,[ConsoleKey]::F4,$true,$true,$false)
        $plain = [ConsoleKeyInfo]::new([char]0,[ConsoleKey]::F3,$false,$false,$false)
        $wrongModifier = [ConsoleKeyInfo]::new([char]0,[ConsoleKey]::F3,$true,$true,$true)
        $detailCount = 0
        $badMasks = @(foreach ($folder in $script:VisualDetail.Keys) {
            foreach ($name in $script:VisualDetail[$folder].Keys) {
                $detailCount++
                $rows = $script:VisualDetail[$folder][$name]
                $old = @(Get-Content -LiteralPath (Join-Path $Root "Assets/Sprites/$folder/$name.txt") -Encoding utf8)
                $expectedHeight = if ($folder -eq 'Produkte') { 8 } else { 2*$old.Count }
                $expectedWidth = if ($folder -eq 'Produkte') { 8 } else { $old[0].Length }
                if ($rows.Count -ne $expectedHeight) { "$folder/${name}: Höhe"; continue }
                for ($row=0; $row -lt $rows.Count; $row+=2) {
                    $rendered = Format-DetailPixelRow -Upper $rows[$row] -Lower $rows[$row+1] -BodyRole 'Spieler'
                    if ((Get-CuiTextWidth $rendered) -ne $expectedWidth) { "$folder/${name}: Breite" }
                }
            }
        })
        $mixed = Format-DetailPixelRow -Upper '.DD.B' -Lower 'DD.B.' -BodyRole 'Spieler'
        $pixelRecord = $records | Where-Object Id -eq 'pixel'
        $codeLines = @(Get-ArchiveReadingLines -Text $pixelRecord.Text -Width 35)
        $adapterSample = [xml]'<section><h2>Titel</h2><p>Text &amp; Daten</p><ul><li>Liste</li></ul><table><tr><td>A</td><td>B</td></tr></table><pre><code>$x = 1</code></pre><aside data-view="archive">Notiz</aside><script>NICHT AUSFÜHREN</script></section>'
        $sampleText = @(Convert-ArchiveHtmlContent $adapterSample.DocumentElement) -join "`n"
        [pscustomobject]@{
            Chapters=$records.Count
            UniqueIds=@($records.Id | Sort-Object -Unique).Count
            BadLinks=$badLinks
            RawScriptCorrect=$rawScriptCorrect
            SeparationCorrect=$separationCorrect
            ProjectSections=$project.Count
            HistorySections=$history.Count
            HasLatest=(@($history | Where-Object Title -like "$(Get-JrpgVersion) *").Count -eq 1)
            Shortcut=(Test-ArchiveShortcut $shortcut)
            RejectsOtherKeys=((-not (Test-ArchiveShortcut $unsafe)) -and (-not (Test-ArchiveShortcut $plain)) -and (-not (Test-ArchiveShortcut $wrongModifier)))
            DetailCount=$detailCount
            BadMasks=$badMasks.Count
            Glyphs=($mixed -ceq '▄█▀▄▀')
            HasCode=($pixelRecord.Text.Contains('$PSStyle.Foreground'))
            HasNotes=($pixelRecord.Text.Contains('RANDNOTIZ DER WERKSTATT'))
            AdapterCorrect=($sampleText.Contains('Text & Daten') -and $sampleText.Contains('A | B') -and $sampleText.Contains('$x = 1') -and $sampleText.Contains('Notiz') -and -not $sampleText.Contains('NICHT AUSFÜHREN'))
            FrameWidthCorrect=(@(25,40,79,104) | ForEach-Object { (Get-CuiTextWidth (Format-ArchiveFrameRow 'Eintrag' $_)) -eq $_ }) -notcontains $false
            ReadingWidthCorrect=(@($codeLines | Where-Object { (Get-CuiTextWidth $_) -gt 35 }).Count -eq 0)
        }
    } $projectRoot
    Assert-True ($result.Chapters -ge 18 -and $result.Chapters -eq $result.UniqueIds) 'Technische Kapitel mit eindeutigen IDs'
    $linkStatus = if ($result.BadLinks.Count) { 'Ungültige Verweise: ' + ($result.BadLinks -join ', ') }
        else { 'Lokale HTML-Verweise und Syntax externer Links geprüft' }
    Assert-True ($result.BadLinks.Count -eq 0) $linkStatus
    Assert-True $result.SeparationCorrect 'HTML, CSS und JavaScript getrennt und lokal verknüpft'
    Assert-True $result.RawScriptCorrect 'JavaScript ohne versehentliche XML-Entities'
    Assert-True ($result.ProjectSections -ge 8 -and $result.HistorySections -ge 38 -and $result.HasLatest) 'Projektakte und vollständige Entwicklungschronik'
    Assert-True ($result.Shortcut -and $result.RejectsOtherKeys) 'Archivshortcut ohne Alt+F4'
    Assert-True ($result.DetailCount -eq 33 -and $result.BadMasks -eq 0 -and $result.Glyphs) 'Detailmasken und Halbpixelgeometrie'
    Assert-True ($result.HasCode -and $result.HasNotes -and $result.AdapterCorrect -and $result.ReadingWidthCorrect -and $result.FrameWidthCorrect) 'Archivadapter erhält Text, Code, Tabellen und Notizen; Skripte ignoriert'
}
