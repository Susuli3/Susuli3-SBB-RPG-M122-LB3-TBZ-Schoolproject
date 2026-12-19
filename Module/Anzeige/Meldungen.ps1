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
    if ($null -ne $Game.Battle) {
        if ($null -eq $Game.Battle.PSObject.Properties['BattleLog']) {
            $Game.Battle | Add-Member -NotePropertyName BattleLog -NotePropertyValue @()
        }
        $Game.Battle.BattleLog = @($Message) + @($Game.Battle.BattleLog | Select-Object -First 9)
    }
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
    $playerEntries = @(if ($null -ne $Game.Battle -and $null -ne $Game.Battle.PSObject.Properties['BattleLog']) { $Game.Battle.BattleLog | Select-Object -First ([int]$script:Prefs.Logs) })
    $enemyEntries = @($Game.EnemyEventLog | Select-Object -First ([int]$script:Prefs.Logs))
    if ($playerEntries.Count -eq 0) { $playerEntries = @((Get-GameText 'Kampfmenue.KeineKampfmeldungen')) }
    if ($enemyEntries.Count -eq 0) { $enemyEntries = @((Get-GameText 'Kampfmenue.KeineKampfmeldungen')) }
    $leftLines = @( (Format-CuiAccent (Get-GameText 'Meldungen.LetzteMeldungenDeinZug') 'Auswahl'); foreach ($entry in $playerEntries) { '- ' + [string]$entry } )
    $rightLines = @( (Format-CuiAccent (Get-GameText 'Meldungen.LetzteMeldungenGegner') 'Gegner'); foreach ($entry in $enemyEntries) { '- ' + [string]$entry } )
    Write-GameMessage ''
    foreach ($line in @(Format-CuiColumns -Left $leftLines -Right $rightLines)) { Write-GameMessage $line }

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
