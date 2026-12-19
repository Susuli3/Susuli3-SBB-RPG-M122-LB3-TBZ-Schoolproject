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


# Fensterhöhe bestimmt die Dichte der Zugdarstellung, nicht die Schriftgrösse.
function Get-DisplayHeight {
    try {
        $height = [int]$Host.UI.RawUI.WindowSize.Height
        if ($height -ge 8) { return $height }
    }
    catch { }
    return 30
}

# Show-Section: Zeigt eine grosse Überschrift als Bereichstrennung.
function Show-Section([string]$Title) {
    Say ''
    $separatorWidth = [Math]::Min(180, (Get-DisplayWidth) - 1)
    Say (Format-CuiAccent ('  ' + $Title))
    Say ('=' * $separatorWidth)
}


# Show-Subsection: Zeigt eine kleine Überschrift für Informationen innerhalb einer Ansicht.
function Show-Subsection([string]$Title) {
    Say ''
    Say (Format-CuiAccent ('  ' + $Title) 'Subheading')
    $separatorWidth = [Math]::Min(100, (Get-DisplayWidth) - 3)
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


