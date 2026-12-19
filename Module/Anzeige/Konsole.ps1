#requires -Version 7.6
<#
Konsole.ps1 - Terminal-Helfer
Schreibt Text, Überschriften und Menüoptionen; liest die Eingabe.

Diese Implementierungsdatei wird von Anzeige.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Write-GameMessage: Gibt eine Textzeile aus; gemeinsame Ausgabestelle für alle Spielbereiche.
function Write-GameMessage([string]$Message) {
    $margin = ' ' * (Get-CuiMargin)
    foreach ($line in ($Message -split '\r?\n')) {
        if ($line.Length -eq 0) { Write-Host ''; continue }
        # Sehr lange Fremdtexte bleiben lesbar und erhalten keinen zusätzlichen Rand.
        if ((Get-CuiTextWidth $line) -gt (Get-DisplayWidth)) { Write-Host $line }
        else {
            $outputLine = $margin + $line
            # Ein neutrales Zeichen hinter farbigen Panels verhindert Hintergrundfarbe
            # bis zum Terminalrand (auch wenn ein Host Leerzeichen beim Zeilenende behandelt).
            if ((Test-CuiAnsiSupport) -and $line.Contains("`e[")) {
                $outputLine += $PSStyle.Reset
                if ((Get-CuiTextWidth $outputLine) -lt (Get-CuiPhysicalWidth)) { $outputLine += ' ' }
            }
            Write-Host $outputLine
        }
    }
}


# Clear-ScreenSafe: Räumt das Terminal. try/catch verhindert Absturz in nicht-interaktiven Hosts.
function Clear-ScreenSafe { try { Clear-Host } catch { Write-Verbose ('Konsolenfunktion nicht verfügbar: ' + $_.Exception.Message) } }


# Get-DisplayWidth: Eine Stelle fuer die Fensterbreite aller Spielansichten.
# Ein Zeichen Reserve verhindert unerwuenschte Terminal-Autoumbrueche.
# Ein nicht-interaktiver Host verwendet deshalb 79 statt 80 Zeichen.
function Get-CuiPhysicalWidth {
    try {
        $width = [int]$Host.UI.RawUI.WindowSize.Width
        if ($width -ge 25) { return ($width - 1) }
    }
    catch { Write-Verbose ('Konsolenfunktion nicht verfügbar: ' + $_.Exception.Message) }
    return 79
}


# Ein breiter Bildschirm erhält einen zentrierten, begrenzten Inhaltsbereich.
function Get-DisplayWidth {
    $physicalWidth = Get-CuiPhysicalWidth
    if ($physicalWidth -lt 60) { return $physicalWidth }
    return [Math]::Min(156, $physicalWidth - 6)
}
function Get-CuiMargin {
    return [int][Math]::Floor(((Get-CuiPhysicalWidth) - (Get-DisplayWidth)) / 2)
}

# Fensterhöhe bestimmt die Dichte der Zugdarstellung, nicht die Schriftgrösse.
function Get-DisplayHeight {
    try {
        $height = [int]$Host.UI.RawUI.WindowSize.Height
        if ($height -ge 8) { return $height }
    }
    catch { Write-Verbose ('Konsolenfunktion nicht verfügbar: ' + $_.Exception.Message) }
    return 30
}

# Show-Section: Zeigt eine grosse Überschrift als Bereichstrennung.
function Show-Section([string]$Title) {
    $separatorWidth = [Math]::Min(180, (Get-DisplayWidth) - 1)
    foreach ($titleLine in @(Split-DisplayText -Text $Title -Width ($separatorWidth - 2))) {
        Write-GameMessage (Format-CuiPanelLine -Text ('  ' + $titleLine) -Width $separatorWidth -Role 'Titel')
    }
    if ((Get-DisplayHeight) -ge 32) { Write-GameMessage '' }
}


# Show-Subsection: Zeigt eine kleine Überschrift für Informationen innerhalb einer Ansicht.
function Show-Subsection([string]$Title) {
    Write-GameMessage (Format-CuiAccent ('  ▪ ' + $Title) 'Subheading')
}


# Show-MenuOption: Stellt eine auswählbare Menüoption einheitlich dar.
function Show-MenuOption([string]$Key, [string]$Description) {
    $panelWidth = [Math]::Min(104,(Get-DisplayWidth))
    foreach ($line in @(Format-SimpleMenuOption -Key $Key -Description $Description -MaxWidth ($panelWidth - 1) -Indent 1)) {
        $styledLine = [regex]::Replace($line, '\[[^]]+\]', { param($keyMatch) Format-CuiAccent $keyMatch.Value 'Key' })
        Write-GameMessage (Format-CuiPanelLine -Text $styledLine -Width $panelWidth)
    }
}

# Wait-GameConfirmation: Wartet auf Enter, damit eine Meldung vor der nächsten Ansicht lesbar bleibt.
function Wait-GameConfirmation([string]$Message = (Get-GameText 'Konsole.WeiterMitEnter')) { Read-Host ((' ' * (Get-CuiMargin)) + $Message) | Out-Null }


# Read-Choice: Liest eine Eingabe, entfernt Leerzeichen und macht sie gross für das switch.
function Read-Choice([string]$Prompt) {
    $answer = Read-Host ((' ' * (Get-CuiMargin)) + $Prompt)
    return ([string]$answer).Trim().ToUpperInvariant()
}



# Alle nummerierten Listen verwenden dieselbe Grenze. 0 bleibt die Zurück-Taste.
function ConvertTo-SelectionIndex {
    [CmdletBinding()]
    param (
        [AllowEmptyString()] [AllowNull()] [string] $Text,
        [ValidateRange(0, 2147483647)] [int] $Count
    )
    $number = 0
    if ($Text -notmatch '^[0-9]+$' -or -not [int]::TryParse($Text, [ref]$number)) { return -1 }
    if ($number -lt 1 -or $number -gt $Count) { return -1 }
    return ($number - 1)
}
