#requires -Version 7.6
<#
Konsole.ps1 - Terminal-Helfer
Schreibt Text, Überschriften und Menüoptionen; liest die Eingabe.

Diese Implementierungsdatei wird von Anzeige.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Say: Gibt eine Textzeile aus; gemeinsame Ausgabestelle für alle Spielbereiche.
function Say([string]$Message) { Write-Host $Message }


# Clear-ScreenSafe: Räumt das Terminal. try/catch verhindert Absturz in nicht-interaktiven Hosts.
function Clear-ScreenSafe { try { Clear-Host } catch {} }


# Get-DisplayWidth: Eine Stelle fuer die Fensterbreite aller Spielansichten.
# Ein Zeichen Reserve verhindert unerwuenschte Terminal-Autoumbrueche.
# Ein nicht-interaktiver Host verwendet deshalb 79 statt 80 Zeichen.
function Get-DisplayWidth {
    try {
        $width = [int]$Host.UI.RawUI.WindowSize.Width
        if ($width -ge 25) { return ($width - 1) }
    }
    catch { }
    return 79
}


# Einfache Textausgabe bleibt in umgeleiteten/ungeeigneten Terminals verfuegbar.
# ANSI-Ausgabe ist optional und hat KEINEN Einfluss auf die Spiellogik.
function Test-CuiAnsiSupport {
    if ($env:NO_COLOR -or $env:SBB_JRPG_NO_COLOR -eq '1') { return $false }
    try {
        if ([Console]::IsOutputRedirected) { return $false }
        if (-not $Host.UI.SupportsVirtualTerminal) { return $false }
        return $true
    }
    catch { return $false }
}

function Format-CuiAccent([string]$Text, [string]$Tone = 'Heading') {
    if (-not (Test-CuiAnsiSupport)) { return $Text }
    $foreground = switch ($Tone) {
        'Key' { $PSStyle.Foreground.BrightCyan }
        'Subheading' { $PSStyle.Foreground.BrightYellow }
        default { $PSStyle.Foreground.BrightCyan + $PSStyle.Bold }
    }
    return ($foreground + $Text + $PSStyle.Reset)
}

# Show-Section: Zeigt eine grosse Überschrift als Bereichstrennung.
function Show-Section([string]$Title) {
    Say ''
    $separatorWidth = [Math]::Min(72, (Get-DisplayWidth) - 1)
    Say ('=' * $separatorWidth)
    Say (Format-CuiAccent ('  ' + $Title))
    Say ('=' * $separatorWidth)
}


# Show-Subsection: Zeigt eine kleine Überschrift für Informationen innerhalb einer Ansicht.
function Show-Subsection([string]$Title) {
    Say ''
    Say (Format-CuiAccent ('  ' + $Title) 'Subheading')
    $separatorWidth = [Math]::Min(58, (Get-DisplayWidth) - 3)
    Say ('  ' + ('-' * $separatorWidth))
}


# Show-MenuOption: Stellt eine auswählbare Menüoption einheitlich dar.
function Show-MenuOption([string]$Key, [string]$Description) {
    foreach ($line in @(Format-SimpleMenuOption -Key $Key -Description $Description)) {
        if (Test-CuiAnsiSupport) {
            $pattern = '^(\s*)(\[[^]]+\])(.*)$'
            if ($line -match $pattern) {
                Say ($Matches[1] + (Format-CuiAccent $Matches[2] 'Key') + $Matches[3])
                continue
            }
        }
        Say $line
    }
}


# Pause-Info: Wartet auf Enter, damit eine Meldung vor der nächsten Ansicht lesbar bleibt.
function Pause-Info([string]$Message = (Get-GameText 'Konsole.WeiterMitEnter')) { Read-Host $Message | Out-Null }


# Read-Choice: Liest eine Eingabe, entfernt Leerzeichen und macht sie gross für das switch.
function Read-Choice([string]$Prompt) {
    $answer = Read-Host $Prompt
    return ([string]$answer).Trim().ToUpperInvariant()
}


# Show-HealthBar: Eine rein textbasierte, immer lesbare Statusleiste.
# Die Anzeige verwendet nur ASCII und benötigt weder Farben noch ANSI.
function Format-HealthBar([string]$Label, [int]$Value, [int]$Maximum) {
    $maxSafe = [Math]::Max(1, $Maximum)
    $ratio = [Math]::Max(0.0, [Math]::Min(1.0, $Value / [double]$maxSafe))
    $filled = [Math]::Max(0, [Math]::Min(18, [int][Math]::Round($ratio * 18)))
    $bar = ('#' * $filled) + ('-' * (18 - $filled))
    return ('    {0} [{1}] {2}/{3}' -f $Label, $bar, $Value, $Maximum)
}

function Show-HealthBar([string]$Label, [int]$Value, [int]$Maximum) {
    Say (Format-HealthBar $Label $Value $Maximum)
}

# Animationen sind rein optisch. Beim Umleiten von Ein-/Ausgaben oder bei
# fehlender Konsolenunterstützung erfolgt keine Bewegung. Niemals für Tests.
function Test-ConsoleAnimation {
    if ($env:SBB_JRPG_ANIMATIONS -eq '0') { return $false }
    try {
        if ([Console]::IsOutputRedirected -or [Console]::IsInputRedirected) { return $false }
        if ([Console]::BufferWidth -lt 25 -or [Console]::BufferHeight -lt 4) { return $false }
        return $true
    }
    catch { return $false }
}

# Show-ConsolePulse: Kurze, optionale Rückmeldung ohne externe Bibliotheken.
# Cursorposition wird nur verwendet, wenn eine echte Konsole vorliegt.
function Show-ConsolePulse([string]$Label = (Get-GameText 'Konsole.Aktion')) {
    if (-not (Test-ConsoleAnimation)) { return }
    try {
        $left = [Console]::CursorLeft
        $top = [Console]::CursorTop
        if ($top -ge [Console]::BufferHeight - 2) { return }
        $width = [Math]::Max(0, [Math]::Min(12, [Console]::BufferWidth - $left - 17))
        if ($width -lt 4) { return }
        for ($step = 1; $step -le 3; $step++) {
            [Console]::SetCursorPosition($left, $top)
            $fill = [Math]::Min($width, [int][Math]::Ceiling($width * $step / 3.0))
            [Console]::Write(('    {0} [{1}{2}]' -f $Label, ('=' * $fill), (' ' * ($width - $fill))))
            Start-Sleep -Milliseconds 55
        }
        [Console]::SetCursorPosition($left, $top)
        [Console]::Write((' ' * ([Math]::Min([Console]::BufferWidth - $left - 1, $width + $Label.Length + 8))))
        [Console]::SetCursorPosition($left, $top)
    }
    catch { } # Ein ungeeigneter Host darf die Spiellogik nie unterbrechen.
}

# Handbuch: Knoten werden über stabile IDs verknüpft. Der vollständige Pfad
# bestimmt den Elternknoten, auch wenn ein Kapitel in mehreren Büchern vorkommt.
function Get-GameGuideChapters {
    foreach ($id in $script:JrpgLanguage.Handbuch.Knoten.Keys) {
        $node = $script:JrpgLanguage.Handbuch.Knoten[$id]
        if (@($node.Abschnitte).Count -gt 0) {
            [pscustomobject]@{ Id = [string]$id; Titel = [string]$node.Titel; Abschnitte = @($node.Abschnitte) }
        }
    }
}

function Get-GameGuideNode([string]$Path) {
    $nodes = $script:JrpgLanguage.Handbuch.Knoten
    $parts = $Path.Split('/')
    if ($parts[0] -cne 'Bibliothek') { throw "Ungültiger Handbuchpfad: $Path" }
    $node = $nodes['Bibliothek']
    for ($i = 1; $i -lt $parts.Count; $i++) {
        $id = $parts[$i]
        if ($id -cnotin $node.Kinder -or -not $nodes.Contains($id)) {
            throw "Ungültiger Handbuchpfad: $Path"
        }
        $node = $nodes[$id]
    }
    return $node
}

function Get-GameGuideStartPath([string]$Topic) {
    $contexts = $script:JrpgLanguage.Handbuch.Kontexte
    if (-not $contexts.Contains($Topic)) { return 'Bibliothek' }
    return [string]$contexts[$Topic]
}

# Leerer Pfad bedeutet: Handbuch schliessen. 0 geht genau einen Knoten zurück.
# H bleibt als Abkürzung zur Bibliothek erhalten; Q schliesst aus jeder Tiefe.
function Get-GameGuideNextPath([string]$Path, [string]$Choice) {
    if ($Choice -eq 'Q') { return '' }
    if ($Choice -eq 'H') { return 'Bibliothek' }
    if ($Choice -eq '0' -or $Choice -eq '') {
        $separator = $Path.LastIndexOf('/')
        if ($separator -lt 0) { return '' }
        return $Path.Substring(0, $separator)
    }
    $node = Get-GameGuideNode $Path
    $number = 0
    if ([int]::TryParse($Choice, [ref]$number) -and $number -ge 1 -and $number -le @($node.Kinder).Count) {
        return ($Path + '/' + $node.Kinder[$number - 1])
    }
    return $Path
}

function Show-GameHelp([string]$Topic = 'Start') {
    $path = Get-GameGuideStartPath $Topic
    $nodes = $script:JrpgLanguage.Handbuch.Knoten
    while ($path -ne '') {
        $node = Get-GameGuideNode $path
        Clear-ScreenSafe
        Show-Section (Get-GameText 'Handbuch.Titel')
        if ($path -eq 'Bibliothek') {
            Say (Get-GameText 'Handbuch.Einleitung')
        }
        else {
            $titles = foreach ($id in $path.Split('/')) { $nodes[$id].Titel }
            $breadcrumb = (Get-GameText 'Handbuch.Pfad') -f ($titles -join ' > ')
            foreach ($line in @(Split-DisplayText -Text $breadcrumb -Width ([Math]::Max(10, (Get-DisplayWidth) - 4)))) { Say ('    ' + $line) }
            Show-Subsection $node.Titel
        }
        foreach ($paragraph in $node.Abschnitte) {
            foreach ($line in @(Split-DisplayText -Text ([string]$paragraph) -Width ([Math]::Max(10, (Get-DisplayWidth) - 4)))) { Say ('    ' + $line) }
            Say ''
        }
        for ($i = 0; $i -lt @($node.Kinder).Count; $i++) {
            Show-MenuOption ([string]($i + 1)) $nodes[$node.Kinder[$i]].Titel
        }
        Say ''
        if ($path -ne 'Bibliothek') { Show-MenuOption '0' (Get-GameText 'Handbuch.Zurueck') }
        else { Show-MenuOption '0' (Get-GameText 'Handbuch.Schliessen') }
        Show-MenuOption 'Q' (Get-GameText 'Handbuch.Schliessen')
        $path = Get-GameGuideNextPath -Path $path -Choice (Read-Choice (Get-GameText 'Handbuch.KapitelNavigation'))
    }
}
