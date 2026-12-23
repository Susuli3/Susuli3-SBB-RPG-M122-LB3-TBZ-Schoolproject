#requires -Version 7.6
# Das Archiv liest nur lokale Dokumente. Kein HTML-Code oder JavaScript wird ausgeführt.
$script:ArchiveProjectRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../../..'))

function Test-ArchiveShortcut([ConsoleKeyInfo]$Key) {
    # F4 bleibt dem Betriebssystem vorbehalten: Alt+F4 kann das Fenster schliessen.
    $required = [ConsoleModifiers]::Alt -bor [ConsoleModifiers]::Shift
    return ($Key.Key -eq [ConsoleKey]::F3 -and $Key.Modifiers -eq $required)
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
        $technical = @(Get-ArchiveTechnicalRecords (Join-Path $script:ArchiveProjectRoot 'Dokumentation/CODE-GUIDE.html'))
        $project = @(Get-ArchiveMarkdownRecords (Join-Path $script:ArchiveProjectRoot 'README.md'))
        $history = @(Get-ArchiveMarkdownRecords (Join-Path $script:ArchiveProjectRoot 'CHANGELOG.md'))
        # Museumsexponate verwenden die Originalmasken und dokumentierte Entwicklungsgeschichte.
        $museum = @(
            [pscustomobject]@{ Title='Exponat 01 – Die erste Pixel-Lok'; Art=$script:VisualOriginal.Zuege.LokRechts; Text='Die erste native Pixel-Generation ist hier erhalten. Heute verwendet die Engine zwei Farben pro Terminalzelle. Im Archiv bleibt diese Lok bewusst ein historisches Stück.' }
            [pscustomobject]@{ Title='Exponat 02 – Der Doppelstock'; Art=$script:VisualOriginal.Zuege.Doppelstock; Text='Vom einfachen Zug zur variablen Formation. Seit v0.7 sind Wagen eigenständige Bestandteile mit eigenen Werten. Hier steht das ursprüngliche Vollblock-Modell.' }
            [pscustomobject]@{ Title='Exponat 03 – Der Rahmenkrieg'; Art=$script:VisualOriginal.Zuege.Entgleist; Text='Ein Rahmen, ein Pfeil, mehrere Subversionen. Die Werkstatt lernte einiges über Terminalgeometrie. Die Chronik hält die einzelnen Schritte fest.' }
        )
        $museum += @($technical | Where-Object { $_.Id -in @('pixel','navigation','entscheidungen','archiv','mitwirkende') })
        $terminal = @(Get-Content -LiteralPath (Join-Path $script:ArchiveProjectRoot 'Assets/Sprites/Archiv/Terminal.txt') -Encoding utf8)
        $home = @(
            [pscustomobject]@{ Title='Projektakte'; Art=$terminal; Text="README / $($project.Count) Abschnitte. Der Weg von der Schulaufgabe zur eigenen Werkstatt." }
            [pscustomobject]@{ Title='Technische Betriebsakten'; Text="CODE-GUIDE / $($technical.Count) Akten. Die echten technischen Kapitel, hier in der internen Leseansicht." }
            [pscustomobject]@{ Title='Entwicklungschronik'; Text="CHANGELOG / $($history.Count) Einträge. Alle dokumentierten Entwicklungsstände. Auch Umwege gehören dazu." }
            [pscustomobject]@{ Title='Werkstattmuseum'; Art=$script:VisualOriginal.Zuege.LokRechts; Text="$($museum.Count) Exponate und Akten. Historische Pixelmasken, alte Entscheidungen und Erinnerungen." }
            [pscustomobject]@{ Title='Die Verantwortlichen'; Text='Martim & Loris – ICT M122 LB3. Eine persönliche Nachricht aus dem Maschinenraum.' }
            [pscustomobject]@{ Title='Archiv verlassen'; Text='Die normale Spieloberfläche wird wiederhergestellt. Kein Spielstand wurde verändert.' }
        )
        $message = [pscustomobject]@{
            Title='Nachricht aus der Werkstatt'
            Art=$terminal
            Text=@'
## FÜR MARTIM LOPES MENA UND LORIS MARIOTTI

Aus einer PowerShell-Aufgabe wurde ein Eisenbahn-JRPG mit eigener Pixel-Engine, einem Stellwerk für Kampfphasen und einer Bibliothek hinter dem Titelbildschirm.

Danke fürs genaue Hinschauen – selbst der kleinste Auswahlrahmen zählt.

## RANDNOTIZ DER WERKSTATT
Du wolltest fast das Spiel schliessen. Stattdessen hast du den Maschinenraum gefunden. Die Werkstatt übernimmt keine Verantwortung für verspätete Fantasie-Fahrpläne.
'@
        }
        # Kurze Eröffnung nach erfolgreichem Lesen der Quellen, keine simulierten Systemprüfungen.
        if ((Test-ConsoleAnimation) -and (Get-DisplayHeight) -ge 15) {
            Clear-ScreenSafe
            Show-CenteredLine (Format-CuiAccent 'WERKSTATT-OS / AKTENVERBINDUNG' 'Warnung')
            foreach ($row in @('Projektakte gelesen','Betriebsakten gelesen','Chronik gelesen')) {
                Show-CenteredLine (Format-CuiAccent ('▪ ' + $row) 'Auswahl')
                if ($script:DisplaySession.Active -eq 'Avalonia') { Send-JrpgFrame 'Bild' }
                Start-Sleep -Milliseconds ([int](12000 / [int]($script:Prefs.Speed -split ' ')[0]))
            }
            Show-CenteredLine (Format-CuiAccent 'ZUGANG GEWÄHRT' 'Warnung')
            if ($script:DisplaySession.Active -eq 'Avalonia') { Send-JrpgFrame 'Bild' }
            Start-Sleep -Milliseconds ([int](18000 / [int]($script:Prefs.Speed -split ' ')[0]))
        }
        $selection = 0
        while ($true) {
            $selection = Read-ArchiveIndex -Title 'INTERNES BETRIEBSARCHIV' -Records $home -InitialIndex $selection
            switch ($selection) {
                0 { Show-ArchiveCollection 'PROJEKTAKTE' $project }
                1 { Show-ArchiveCollection 'BETRIEBSAKTEN' $technical }
                2 { Show-ArchiveCollection 'CHRONIK' $history }
                3 { Show-ArchiveCollection 'WERKSTATTMUSEUM' $museum }
                4 { Show-ArchiveRecord $message }
                default { return }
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
