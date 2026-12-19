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
    $physicalWidth = Get-CuiPhysicalWidth
    foreach ($line in ($Message -split '\r?\n')) {
        $outputLine = if ($line.Length -eq 0) { '' } elseif ((Get-CuiTextWidth $line) -gt (Get-DisplayWidth)) { $line } else { $margin + $line }
        if (Test-KeyboardNavigation) {
            if ((Get-CuiTextWidth $outputLine) -gt $physicalWidth) {
                foreach ($wrappedLine in @(Split-DisplayText -Text (Remove-CuiStyle $outputLine) -Width $physicalWidth)) { $script:MenuPageLines.Add($wrappedLine) }
            } else { $script:MenuPageLines.Add([string]$outputLine) }
        }
        if ((Test-CuiAnsiSupport) -and $outputLine.Contains("`e[")) {
            $outputLine += $PSStyle.Reset
            if ((Get-CuiTextWidth $outputLine) -lt $physicalWidth) { $outputLine += ' ' }
        }
        if ($script:DisplaySession.Active -eq 'Avalonia') { Write-JrpgRaw ($outputLine + "`r`n") }
        else { Write-Host $outputLine }
    }
}


# Clear-ScreenSafe: Räumt das Terminal. try/catch verhindert Absturz in nicht-interaktiven Hosts.
function Clear-ScreenSafe {
    param([int]$BattleCars = 0)
    Reset-MenuNavigation
    $script:MenuPageLines.Clear()
    if ($script:DisplaySession.Active -eq 'Avalonia') {
        # Das alte Zweispaltenlayout benötigt 16 Zeichen pro Segment.
        # Die eigene Skalierung bleibt vorrangig. Beim Seitenwechsel zurücksetzen.
        $view = $script:DisplaySession
        $view.Columns = $view.BaseColumns
        $view.Rows = $view.BaseRows
        if ($BattleCars -gt 0 -and $script:Prefs.Scale -eq 'Auto') {
            $view.Columns = [Math]::Clamp(32 * ($BattleCars + 1) + 16, 180, 212)
            $view.Rows = [int]($view.Columns * 9 / 32)
        }
        [void]$script:DisplaySession.Buffer.Clear()
        Write-JrpgRaw "`e[2J`e[H"
        return
    }
    try { Clear-Host } catch { Write-Verbose $_.Exception.Message }
}


# Get-DisplayWidth: Eine Stelle fuer die Fensterbreite aller Spielansichten.
# Ein Zeichen Reserve verhindert unerwuenschte Terminal-Autoumbrueche.
# Ein nicht-interaktiver Host verwendet deshalb 79 statt 80 Zeichen.
function Get-CuiPhysicalWidth {
    if ($script:DisplaySession.Active -eq 'Avalonia') { return ($script:DisplaySession.Columns - 1) }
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
    return [Math]::Min(220, $physicalWidth - 6)
}
function Get-CuiMargin {
    return [int][Math]::Floor(((Get-CuiPhysicalWidth) - (Get-DisplayWidth)) / 2)
}

# Fensterhöhe bestimmt die Dichte der Zugdarstellung, nicht die Schriftgrösse.
function Get-DisplayHeight {
    if ($script:DisplaySession.Active -eq 'Avalonia') { return $script:DisplaySession.Rows }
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
    if (Test-KeyboardNavigation) {
        $lines = @(Split-DisplayText -Text $Description -Width ($panelWidth - 4))
        Show-CuiCardGrid -Cards @([pscustomobject]@{ Key = $Key; Label = $Description; Lines = $lines }) -ColumnWidth $panelWidth -ColumnCount 1 -Compact
    }
    else {
        foreach ($line in @(Format-SimpleMenuOption -Key $Key -Description $Description -MaxWidth ($panelWidth - 1) -Indent 1)) {
            Write-GameMessage (Format-CuiPanelLine -Text $line -Width $panelWidth)
        }
    }
}

# Eine Bestätigung akzeptiert Enter, Leertaste oder Escape.
function Wait-GameConfirmation([string]$Message = (Get-GameText 'Konsole.WeiterMitEnter')) {
    Reset-MenuNavigation
    if (Test-KeyboardNavigation) {
        Write-GameMessage $Message
        do { $pressedKey = (Read-JrpgKey) } until ($pressedKey.Key -in @('Enter','Spacebar','Escape'))
    }
    else { [void](Read-JrpgText ((' ' * (Get-CuiMargin)) + $Message)) }
}

# Die sichtbaren Karten speichern interne IDs. Nach Übernahme wird die Registrierung geleert, bevor das nächste Menü aufgebaut wird.
function Read-Choice([string]$Prompt, [string]$CancelKey = '0', [int]$InitialIndex = 0, [switch]$AllowPaging, [switch]$AllowArchive) {
    $entries = @($script:MenuEntries.ToArray())
    Reset-MenuNavigation
    if ((Test-KeyboardNavigation) -and $entries.Count -gt 0) {
        # Dialoge mit eigener Vorwahl (z.B. Nein) haben immer Vorrang.
        $remember = $script:Prefs.Remember -eq 'Ein' -and -not $PSBoundParameters.ContainsKey('InitialIndex')
        $memory = $script:DisplaySession.Memory
        $id = $Prompt + '|' + ($entries.Key -join '|')
        if ($remember -and $memory.ContainsKey($id)) { $InitialIndex = $memory[$id] }
        $answer = (Read-KeyboardMenu -Entries $entries -CancelKey $CancelKey -InitialIndex $InitialIndex -AllowPaging:$AllowPaging -AllowArchive:$AllowArchive)
        if ($remember -and $answer -notin @($CancelKey,'0','JA','ARCHIVE','PAGEUP','PAGEDOWN')) {
            $memory[$id] = [Math]::Max(0,[array]::IndexOf(@($entries.Key),$answer))
        }
        return $answer
    }
    $answer = Read-JrpgText ((' ' * (Get-CuiMargin)) + $Prompt)
    if ($null -eq $answer) { throw [OperationCanceledException]::new('Eingabe beendet.') }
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
