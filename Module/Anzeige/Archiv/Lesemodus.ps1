#requires -Version 7.6
# Zeilenumbruch, Code und Notizen; Lesen und Aktenwechsel bleiben getrennt.
function Get-ArchiveReadingLines([string]$Text, [int]$Width) {
    $code = $false
    $note = $false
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
            $note = $Matches[1] -eq 'RANDNOTIZ DER WERKSTATT'
            $role = if ($note) { 'Warnung' } else { 'Auswahl' }
            foreach ($part in @(Split-DisplayText -Text ('▪ ' + $Matches[1]) -Width $Width)) { Format-CuiAccent $part $role }
        } else {
            # Markdown-Links bleiben als lesbare Verweise erhalten.
            $role = if ($note) { 'Warnung' } else { 'Text' }
            foreach ($part in @(Split-DisplayText -Text $clean -Width $Width)) { Format-CuiAccent $part $role }
        }
    }
}
# Die Seitenlänge wird bei jeder Eingabe neu berechnet, damit ein verändertes Fenster keine festen Zeilengrenzen erzwingt.
function Show-ArchiveRecord($Record) {
    $firstLine = 0
    while ($true) {
        Clear-ScreenSafe
        $width = Get-ArchiveFrameWidth
        $inside = $width-4
        $lines = @(Get-ArchiveReadingLines -Text ('## ' + $Record.Title) -Width $inside)
        $lines += ''
        if ($Record.PSObject.Properties['Art'] -and $inside -ge 22) {
            foreach ($mask in $Record.Art) {
                $sprite = Format-VisualSpriteRow $mask 'Spieler' -Styled
                $lines += (' ' * [Math]::Max(0,[int][Math]::Floor(($inside-(Get-CuiTextWidth $sprite))/2))) + $sprite
            }
            $lines += ''
        }
        $lines += @(Get-ArchiveReadingLines -Text $Record.Text -Width $inside)
        $pageSize = [Math]::Max(1,(Get-DisplayHeight)-8)
        $firstLine = [Math]::Min($firstLine,[Math]::Max(0,$lines.Count-1))
        $end = [Math]::Min($lines.Count,$firstLine+$pageSize)
        $body = @(for ($i=0;$i -lt $pageSize;$i++) {
            if (($firstLine+$i) -lt $end) { $lines[$firstLine+$i] } else { '' }
        })
        $status = ('ZEILEN {0}-{1}/{2}  |  NUR LESEN' -f $(if ($lines.Count) {$firstLine+1} else {0}),$end,$lines.Count)
        $hint = if ($width -ge 65) { '↑ ↓ Zeile  |  Bild ↑ ↓ Seite  |  Enter Weiter  |  Esc Zurück' } else { '↑↓ Bild↑↓ Enter Esc' }
        Show-ArchiveFrame -Label $Record.Title -Body $body -Status $status -Hint $hint -Width $width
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

# Der lokale Auswahlindex bleibt beim Lesen einer Akte erhalten; Esc kehrt in genau dieselbe Sammlung zurück.
function Show-ArchiveCollection([string]$Title, [object[]]$Records) {
    $selection = 0
    while ($true) {
        $selection = Read-ArchiveIndex -Title $Title -Records $Records -InitialIndex $selection
        if ($selection -lt 0) { return }
        Show-ArchiveRecord $Records[$selection]
    }
}
