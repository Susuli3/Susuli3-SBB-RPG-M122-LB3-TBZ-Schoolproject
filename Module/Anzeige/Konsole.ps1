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
function Pause-Info([string]$Message = 'Weiter mit ENTER') { Read-Host $Message | Out-Null }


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
function Show-ConsolePulse([string]$Label = 'Aktion') {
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

# Kompakte Hilfeseiten statt eines langen Pflicht-Tutorials.
function Show-GameHelp([string]$Topic = 'Start') {
    Clear-ScreenSafe
    Show-Section ('HILFE - ' + $Topic.ToUpperInvariant())
    switch ($Topic.ToUpperInvariant()) {
        'DEPOT' {
            Say '    ZIEL: Zuerst eine Fahrt starten. Geld und XP erhältst du im Kampf.'
            Say '    Zugbau: Gekaufte Wagen müssen im Zug-Builder montiert werden.'
            Say '    Shop: Wagen sind Ausrüstung, Upgrades wirken dauerhaft.'
            Say '    Service: Repariert den Zug kostenlos vor der nächsten Fahrt.'
            Say '    Ein Menüpunkt kann jederzeit mit [0] verlassen werden.'
        }
        'SHOP' {
            Say '    WAGEN: Kaufst du für das Lager. Danach im Builder montieren.'
            Say '    UPGRADES: Dauerhafte Verbesserungen, keine Verbrauchsitems.'
            Say '    MARKT: Beute zum Senken der steigenden Nachfragepreise.'
            Say '    VERTRÄGE: Freiwillige Ziele mit befristetem Einkaufsbonus.'
            Say '    Fähigkeiten der Wagen werden NICHT als Items gekauft.'
        }
        'KAMPF' {
            Say '    [1] Angriff: Gegner-HP senken, kostet keine Energie.'
            Say '    [6] Verteidigen: Nächsten Treffer abschwächen.'
            Say '    [4] Essen: Heilen, wenn du Essen besitzt.'
            Say '    [A] Spezialaktionen: Entgleisen, Kontrolle, Bahnhof, Fähigkeiten.'
            Say '    Ein Angriff senkt nicht sofort die Anzahl der Passagiere.'
            Say '    [8] Wagendetails, [9] speichern, [0] Kampf aufgeben.'
            Say '    Hilfe, Details und ungültige Eingaben kosten keinen Zug.'
        }
        'BUILDER' {
            Say '    Montierte Wagen sind Teil deines Zuges und kämpfen mit.'
            Say '    Lagerwagen sind gekauft, aber NICHT Teil der Formation.'
            Say '    [1] Montieren, [2] Abstellen, [3] umsortieren, [4] verkaufen.'
            Say '    Der vorderste Wagen ist zuerst Angriffen ausgesetzt.'
        }
        'FAHRTEN' {
            Say '    [1] Beginnt die nächste Etappe oder setzt den Kampf fort.'
            Say '    Andere Routen, Regionen und Bosszüge sind optional.'
            Say '    Wenn dein Zug keine HP hat: Im Depot kostenlos reparieren.'
        }
        default {
            Say '    1. Spielstand erstellen und im Depot den Zug ansehen.'
            Say '    2. Unter "Fahrten" die erste Etappe starten.'
            Say '    3. Angreifen, verteidigen oder Essen einsetzen.'
            Say '    4. Nach dem Kampf im Depot reparieren und Wagen kaufen.'
            Say '    Mit [H] gibt es in wichtigen Menüs jederzeit Hilfe.'
        }
    }
    Say ''
    Pause-Info 'Zurück mit ENTER'
}
