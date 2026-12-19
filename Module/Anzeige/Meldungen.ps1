#requires -Version 7.6
<#
Meldungen.ps1 - Ereignisprotokolle
Fuehrt getrennte Listen für Spieler- und Gegnermeldungen.

Diese Implementierungsdatei wird von Anzeige.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Add-GameLog: Speichert eine neue Spielmeldung vorne im Verlauf; höchstens zehn bleiben.
function Add-GameLog($Game, [string]$Message) {
    if ($null -eq $Game) { return }
    if ($null -eq $Game.EventLog) { $Game | Add-Member -NotePropertyName EventLog -NotePropertyValue @() -Force }
    $Game.EventLog = @($Message) + @($Game.EventLog | Select-Object -First 9)
}


# Add-EnemyLog: Protokolliert nur Gegneraktionen; trennt sie von Spielermeldungen.
function Add-EnemyLog($Game, [string]$Message) {
    if ($null -eq $Game) { return }
    if ($null -eq $Game.PSObject.Properties['EnemyEventLog']) {
        $Game | Add-Member -NotePropertyName EnemyEventLog -NotePropertyValue @()
    }
    $Game.EnemyEventLog = @($Message) + @($Game.EnemyEventLog | Select-Object -First 9)
}


# Show-BattleLogs: Zwei kurze Listen statt einer langen Ausgabe im Kampf.
# Es wird nichts gelöscht; die Meldungen bleiben bis zum neuen Kampf gespeichert.
function Show-BattleLogs($Game) {
    if ($null -eq $Game) { return }
    if ($null -eq $Game.PSObject.Properties['EnemyEventLog']) {
        $Game | Add-Member -NotePropertyName EnemyEventLog -NotePropertyValue @()
    }
    if (@($Game.EventLog).Count -gt 0) {
        Show-Subsection (Get-GameText 'Meldungen.LetzteMeldungenDeinZug')
        foreach ($entry in @($Game.EventLog | Select-Object -First 2)) {
            Show-WrappedMessage -Message ([string]$entry)
        }
    }
    if (@($Game.EnemyEventLog).Count -gt 0) {
        Show-Subsection (Get-GameText 'Meldungen.LetzteMeldungenGegner')
        foreach ($entry in @($Game.EnemyEventLog | Select-Object -First 2)) {
            Show-WrappedMessage -Message ([string]$entry)
        }
    }
}


# Show-RecentLog: Zeigt die vier aktuellsten Spielereignisse (z.B. Kauf oder Angriff).
function Show-RecentLog($Game) {
    if ($null -eq $Game -or $null -eq $Game.EventLog -or @($Game.EventLog).Count -eq 0) {
        return
    }
    Show-Subsection (Get-GameText 'Meldungen.LetzteMeldungen')
    foreach ($entry in @($Game.EventLog | Select-Object -First 4)) {
        Show-WrappedMessage -Message ([string]$entry)
    }
}
