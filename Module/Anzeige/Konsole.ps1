#requires -Version 5.1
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
# Ein nicht-interaktiver Host verwendet den gut lesbaren Standard von 80 Zeichen.
function Get-DisplayWidth {
    try {
        $width = [int]$Host.UI.RawUI.WindowSize.Width
        if ($width -ge 25) { return $width }
    }
    catch { }
    return 80
}


# Show-Section: Zeigt eine grosse Überschrift als Bereichstrennung.
function Show-Section([string]$Title) {
    Say ''
    $separatorWidth = [Math]::Min(72, (Get-DisplayWidth) - 1)
    Say ('=' * $separatorWidth)
    Say ('  ' + $Title)
    $separatorWidth = [Math]::Min(72, (Get-DisplayWidth) - 1)
    Say ('=' * $separatorWidth)
}


# Show-Subsection: Zeigt eine kleine Überschrift für Informationen innerhalb einer Ansicht.
function Show-Subsection([string]$Title) {
    Say ''
    Say ('  ' + $Title)
    $separatorWidth = [Math]::Min(58, (Get-DisplayWidth) - 3)
    Say ('  ' + ('-' * $separatorWidth))
}


# Show-MenuOption: Stellt eine auswählbare Menüoption einheitlich dar.
function Show-MenuOption([string]$Key, [string]$Description) {
    $heading = '    [' + $Key + '] '
    $available = [Math]::Max(1, (Get-DisplayWidth) - $heading.Length)
    $wrapped = @(Split-DisplayText -Text $Description -Width $available)

    Say ($heading + $wrapped[0])

    # Lange Optionstexte bleiben vollstaendig lesbar.
    for ($index = 1; $index -lt $wrapped.Count; $index++) {
        Say ((' ' * $heading.Length) + $wrapped[$index])
    }
}


# Pause-Info: Wartet auf Enter, damit eine Meldung vor der nächsten Ansicht lesbar bleibt.
function Pause-Info([string]$Message = 'Weiter mit ENTER') { Read-Host $Message | Out-Null }


# Read-Choice: Liest eine Eingabe, entfernt Leerzeichen und macht sie gross für das switch.
function Read-Choice([string]$Prompt) {
    $answer = Read-Host $Prompt
    return ([string]$answer).Trim().ToUpperInvariant()
}
