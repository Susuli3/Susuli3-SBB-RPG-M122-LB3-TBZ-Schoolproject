#requires -Version 7.6
# Das Archiv liest nur lokale Dokumente. Kein HTML-Code oder JavaScript wird ausgeführt.
$script:ArchiveProjectRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../../..'))

function Test-ArchiveShortcut([ConsoleKeyInfo]$Key) {
    # F4 bleibt dem Betriebssystem vorbehalten: Alt+F4 kann das Fenster schliessen.
    $required = [ConsoleModifiers]::Alt -bor [ConsoleModifiers]::Shift
    return ($Key.Key -eq [ConsoleKey]::F3 -and $Key.Modifiers -eq $required)
}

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

function Get-ArchiveReadingLines([string]$Text, [int]$Width) {
    $code = $false
    foreach ($line in ($Text -split '\r?\n')) {
        if ($line -match '^```') { $code = -not $code; continue }
        if ([string]::IsNullOrWhiteSpace($line)) { ''; continue }
        if ($code) {
            # Code bleibt wortgetreu; lange Zeilen werden an Zellgrenzen geteilt.
            for ($offset = 0; $offset -lt $line.Length; $offset += $Width) {
                Format-CuiAccent ($line.Substring($offset,[Math]::Min($Width,$line.Length-$offset))) 'Warnung'
            }
            continue
        }
        $clean = $line.Replace('**','').Replace('`','')
        if ($clean -match '^#{1,6}\s+(.+)$') {
            foreach ($part in @(Split-DisplayText -Text $Matches[1] -Width $Width)) { Format-CuiAccent $part 'Auswahl' }
        } else {
            # Markdown-Links bleiben als lesbare Verweise erhalten.
            foreach ($part in @(Split-DisplayText -Text $clean -Width $Width)) { Format-CuiAccent $part 'Text' }
        }
    }
}
function Show-ArchiveHeader([string]$Label) {
    $width = [Math]::Min(88,(Get-DisplayWidth))
    Show-CenteredLine (Format-CuiAccent ('═' * $width) 'Auswahl')
    Show-CenteredLine (Format-CuiAccent 'SBB / WERKSTATT-OS  0.20' 'Auswahl')
    foreach ($line in @(Split-DisplayText -Text $Label -Width $width)) { Show-CenteredLine (Format-CuiAccent $line 'Warnung') }
    Show-CenteredLine (Format-CuiAccent ('─' * $width) 'Linie')
}
function Show-ArchiveRecord($Record) {
    $firstLine = 0
    while ($true) {
        Clear-ScreenSafe
        $width = [Math]::Max(10,[Math]::Min(86,(Get-DisplayWidth)-4))
        $lines = @(Get-ArchiveReadingLines -Text $Record.Text -Width $width)
        $titleLines = @(Split-DisplayText -Text $Record.Title -Width ([Math]::Min(88,(Get-DisplayWidth))))
        $pageSize = [Math]::Max(1,(Get-DisplayHeight)-7-$titleLines.Count)
        $firstLine = [Math]::Min($firstLine,[Math]::Max(0,$lines.Count-1))
        Show-ArchiveHeader $Record.Title
        $end = [Math]::Min($lines.Count,$firstLine+$pageSize)
        for ($i=$firstLine; $i -lt $end; $i++) { Show-CenteredLine ($lines[$i] + (' ' * [Math]::Max(0,$width-(Get-CuiTextWidth $lines[$i])))) }
        Show-CenteredLine (Format-CuiAccent ('ZEILEN {0}-{1} / {2}' -f $(if ($lines.Count) {$firstLine+1} else {0}),$end,$lines.Count) 'NebenText')
        foreach ($hint in @(Split-DisplayText -Text '↑ ↓ Zeile | Bild ↑ ↓ Seite | Enter weiter | Esc zurück' -Width (Get-DisplayWidth))) { Show-CenteredLine $hint }
        if (-not (Test-KeyboardNavigation)) {
            $key = Read-Host 'N: weiter / P: zurück / Q: schliessen'
            if ($key -eq 'N') { if ($end -ge $lines.Count) { return }; $firstLine += $pageSize }
            elseif ($key -eq 'P') { $firstLine = [Math]::Max(0,$firstLine-$pageSize) }
            else { return }
            continue
        }
        $pressed = [Console]::ReadKey($true)
        switch ($pressed.Key.ToString()) {
            'Escape' { return }
            'UpArrow' { $firstLine = [Math]::Max(0,$firstLine-1) }
            'DownArrow' { if ($end -lt $lines.Count) { $firstLine++ } }
            'PageUp' { $firstLine = [Math]::Max(0,$firstLine-$pageSize) }
            'PageDown' { if ($end -lt $lines.Count) { $firstLine += $pageSize } }
            'Home' { $firstLine=0 }
            'End' { $firstLine=[Math]::Max(0,$lines.Count-$pageSize) }
            { $_ -in @('Enter','Spacebar') } { if ($end -ge $lines.Count) { return }; $firstLine += $pageSize }
        }
    }
}
function Show-ArchiveCollection([string]$Title, [object[]]$Records) {
    $selection = 0
    while ($true) {
        Clear-ScreenSafe
        Show-ArchiveHeader $Title
        $options = [ordered]@{}
        for ($index=0; $index -lt $Records.Count; $index++) { $options[[string]($index+1)] = $Records[$index].Title }
        $options['0'] = 'Zurück zur Schaltzentrale'
        Show-MenuGrid -Options $options -MaxWidth ([Math]::Min(88,(Get-DisplayWidth))) -Centered
        $answer = Read-Choice -Prompt 'Akte wählen' -InitialIndex $selection
        if ($answer -eq '0' -or [string]::IsNullOrEmpty($answer)) { return }
        $index = ConvertTo-SelectionIndex -Text $answer -Count $Records.Count
        if ($index -ge 0) { $selection=$index; Show-ArchiveRecord $Records[$index] }
    }
}
function Show-DeveloperArchive {
    # Eigene Farbwelt; nach Verlassen wird exakt das vorherige Theme restauriert.
    $previousTheme = $script:VisualTheme
    $retroTheme = @{}
    foreach ($key in $previousTheme.Keys) { $retroTheme[$key] = $previousTheme[$key] }
    $retroTheme.Panel='#15231B'; $retroTheme.Text='#D0E8C9'; $retroTheme.Auswahl='#B3F69B'
    $retroTheme.AuswahlHintergrund='#263E26'; $retroTheme.Linie='#638A59'; $retroTheme.NebenText='#9DBD8D'
    $retroTheme.Titel='#F1C674'; $retroTheme.Warnung='#F1C674'; $retroTheme.Spieler='#9AD77F'
    $retroTheme.Heilung='#C4F5A9'; $retroTheme.Dunkel='#0A160D'; $retroTheme.Dach='#71985D'; $retroTheme.Fenster='#D0E8C9'; $retroTheme.Streifen='#8EA462'; $retroTheme.Raeder='#536B46'
    $script:VisualTheme=$retroTheme
    try {
        $technical = @(Get-ArchiveTechnicalRecords (Join-Path $script:ArchiveProjectRoot 'CODE-GUIDE.html'))
        $project = @(Get-ArchiveMarkdownRecords (Join-Path $script:ArchiveProjectRoot 'README.md'))
        $history = @(Get-ArchiveMarkdownRecords (Join-Path $script:ArchiveProjectRoot 'CHANGELOG.md'))
        while ($true) {
            Clear-ScreenSafe
            Show-ArchiveHeader 'INTERNES BETRIEBSARCHIV'
            if ((Get-DisplayHeight) -ge 40 -and (Get-DisplayWidth) -ge 35) {
                $terminalMask = Join-Path $script:ArchiveProjectRoot 'Assets/Sprites/Archiv/Terminal.txt'
                foreach ($row in Get-Content -LiteralPath $terminalMask -Encoding utf8) { Show-CenteredLine (Format-VisualSpriteRow $row 'Spieler' -Styled) }
                foreach ($line in @(Split-DisplayText -Text 'SPEICHER OK  /  AKTEN LESBAR  /  FAHRPLAN FRAGLICH' -Width (Get-DisplayWidth))) { Show-CenteredLine (Format-CuiAccent $line 'Auswahl') }
                Write-GameMessage ''
            }
            elseif ((Get-DisplayHeight) -ge 30 -and (Get-DisplayWidth) -ge 35) {
                # Absichtlich die ursprüngliche 15 x 5 Maske, nicht die Detail-Engine.
                foreach ($row in $script:VisualSprites.LokRechts) { Show-CenteredLine (Format-VisualSpriteRow $row 'Spieler' -Styled) }
                Show-CenteredLine (Format-CuiAccent 'ARCHIV ONLINE  //  FAHRPLAN FRAGLICH' 'Auswahl')
                Write-GameMessage ''
            }
            foreach ($line in @(Split-DisplayText -Text 'Du wolltest fast das Spiel schliessen. Willkommen im Maschinenraum.' -Width (Get-DisplayWidth))) { Show-CenteredLine $line }
            Show-MenuGrid -Options ([ordered]@{ '1'='Projektakte'; '2'='Technische Betriebsakten'; '3'='Entwicklungschronik'; '4'='Werkstattmuseum'; '0'='Archiv verlassen' }) -MaxWidth ([Math]::Min(88,(Get-DisplayWidth))) -Centered
            switch (Read-Choice 'Archiv') {
                '1' { Show-ArchiveCollection 'PROJEKTAKTE' $project }
                '2' { Show-ArchiveCollection 'BETRIEBSAKTEN' $technical }
                '3' { Show-ArchiveCollection 'CHRONIK' $history }
                '4' {
                    # Inhalt stammt ebenfalls aus den HTML-Akten; die Museumsauswahl ist kuratiert.
                    Show-ArchiveCollection 'MUSEUM / HISTORISCHE AKTEN' @($technical | Where-Object { $_.Id -in @('pixel','navigation','entscheidungen','archiv','mitwirkende') })
                }
                '0' { return }
                '' { return }
            }
        }
    }
    catch {
        Clear-ScreenSafe
        Show-Section 'ARCHIV NICHT VERFÜGBAR'
        Write-GameMessage $_.Exception.Message
        Wait-GameConfirmation
    }
    finally { $script:VisualTheme = $previousTheme; Clear-ScreenSafe }
}
