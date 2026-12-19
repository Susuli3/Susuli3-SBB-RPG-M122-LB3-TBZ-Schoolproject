#requires -Version 7.6
# Lokale Dokumentquellen und semantischer Adapter; keine Darstellung.
function Read-ArchiveHtml([string]$Path) {
    # Das eigene HTML verwendet einen XML-kompatiblen Teilumfang. Keine DTD,
    # keine externen Ressourcen, kein Browser und kein Invoke-Expression.
    $settings = [System.Xml.XmlReaderSettings]::new()
    $settings.DtdProcessing = [System.Xml.DtdProcessing]::Ignore
    $settings.XmlResolver = $null
    $reader = [System.Xml.XmlReader]::Create($Path,$settings)
    try {
        $document = [System.Xml.XmlDocument]::new()
        $document.XmlResolver = $null
        $document.Load($reader)
        return ,$document
    }
    finally { $reader.Dispose() }
}

# Der HTML-Adapter übersetzt die semantischen Elemente, nicht deren Gestaltung.
function Convert-ArchiveHtmlContent($Node) {
    foreach ($element in $Node.ChildNodes) {
        if ($element.NodeType -ne [System.Xml.XmlNodeType]::Element) { continue }
        switch ($element.LocalName) {
            'h2' { } # Der Titel steht schon im Archivkopf.
            'h3' { '## ' + $element.InnerText.Trim(); '' }
            'p' { ($element.InnerText -replace '\s+',' ').Trim(); '' }
            'ul' { foreach ($item in $element.SelectNodes('./li')) { '- ' + ($item.InnerText -replace '\s+',' ').Trim() }; '' }
            'ol' { $index = 0; foreach ($item in $element.SelectNodes('./li')) { $index++; "$index. " + ($item.InnerText -replace '\s+',' ').Trim() }; '' }
            'pre' { '```'; $element.InnerText.TrimEnd() -split '\r?\n'; '```'; '' }
            'table' {
                foreach ($tableRow in $element.SelectNodes('./tr|./thead/tr|./tbody/tr')) {
                    ($tableRow.SelectNodes('./th|./td') | ForEach-Object { ($_.InnerText -replace '\s+',' ').Trim() }) -join ' | '
                }
                ''
            }
            'aside' {
                if ($element.GetAttribute('data-view') -eq 'archive') {
                    '## RANDNOTIZ DER WERKSTATT'; ($element.InnerText -replace '\s+',' ').Trim(); ''
                }
            }
            'figure' { foreach ($caption in $element.SelectNodes('./figcaption')) { 'Schaubild: ' + $caption.InnerText.Trim() }; '' }
        }
    }
}
# Die Kapitel-ID ist stabil und dient auch dem Museum. Der sichtbare Titel kann für die Archivansicht abweichen.
function Get-ArchiveTechnicalRecords([string]$Path) {
    $document = Read-ArchiveHtml $Path
    foreach ($section in $document.SelectNodes('//main/section')) {
        $title = $section.SelectSingleNode('./h2')
        if ($null -eq $title) { continue }
        $archiveTitle = $section.GetAttribute('data-archive-title')
        if ([string]::IsNullOrWhiteSpace($archiveTitle)) { $archiveTitle = $title.InnerText }
        [pscustomobject]@{ Id = $section.GetAttribute('id'); Title = $archiveTitle; Text = (@(Convert-ArchiveHtmlContent $section) -join "`n") }
    }
}

# Markdown bleibt die einzige Quelle für README und Änderungsverlauf.
# Überschriften innerhalb von Codebeispielen dürfen nicht versehentlich neue Akten erzeugen.
function Get-ArchiveMarkdownRecords([string]$Path) {
    $heading = 'Einleitung'
    $lines = [System.Collections.Generic.List[string]]::new()
    $index = 0
    $inCode = $false
    foreach ($line in Get-Content -LiteralPath $Path -Encoding utf8) {
        if ($line -match '^```') { $inCode = -not $inCode }
        if (-not $inCode -and $line -match '^#{1,2}\s+(.+)$') {
            if ($lines.Count -gt 0 -and -not [string]::IsNullOrWhiteSpace(($lines -join ''))) {
                $index++
                [pscustomobject]@{ Id = [string]$index; Title = $heading; Text = $lines -join "`n" }
            }
            $heading = $Matches[1]; $lines.Clear()
        } else { $lines.Add($line) }
    }
    if ($lines.Count -gt 0 -and -not [string]::IsNullOrWhiteSpace(($lines -join ''))) {
        [pscustomobject]@{ Id = [string]($index + 1); Title = $heading; Text = $lines -join "`n" }
    }
}

