#requires -Version 7.6
# Kampfabschluss und Anzeige der Belohnungen.

# Complete-BattleWithSummary: Eine sichtbare Ergebnisansicht verhindert,
# dass Siegesmeldungen beim automatischen Depot-Wechsel verschwinden.
# Complete-Battle bleibt die einzige Funktion, die Belohnungen/Strafen vergibt.
function Complete-BattleWithSummary($Game) {
    $moneyBefore = [int]$Game.Player.Money
    $xpBefore = [int]$Game.XP
    $levelBefore = [int]$Game.Level

    $battleResult = Complete-Battle -Game $Game -Quiet -PassThru
    Clear-ScreenSafe
    $resultScene = if ($battleResult.Victory) { 'Sieg' } else { 'Niederlage' }
    Show-SceneHeader (Get-GameText 'Kampfmenue.Kampfergebnis') $resultScene
    foreach ($resultMessage in $battleResult.Messages) { Write-GameMessage $resultMessage }

    $moneyDifference = [int]$Game.Player.Money - $moneyBefore
    $xpDifference = [int]$Game.XP - $xpBefore
    Write-GameMessage ''
    Show-Subsection (Get-GameText 'Kampfmenue.Fortschritt')
    $moneyDifferenceText = if ($moneyDifference -gt 0) {
        '+' + $moneyDifference
    }
    else {
        [string]$moneyDifference
    }
    Show-InlineFields -Fields @(
        ((Get-GameText 'Kampfmenue.Geld0Chf') -f $moneyDifferenceText)
        ((Get-GameText 'Kampfmenue.GuthabenChf0') -f $Game.Player.Money)
    )
    Show-InlineFields -Fields @(
        ((Get-GameText 'Kampfmenue.Xp0Gesamt1') -f $xpDifference, $Game.XP)
        ((Get-GameText 'Kampfmenue.Stufe0') -f $Game.Level)
    )
    if ([int]$Game.Level -gt $levelBefore) {
        Write-GameMessage ((Get-GameText 'Kampfmenue.NeueStufeErreicht0') -f $Game.Level)
    }
    if ($null -ne $Game.LastBattleSettlement) {
        $evaluation = $Game.LastBattleSettlement
        Show-Subsection (Get-GameText 'Kampfmenue.Leistungsbewertung')
        Show-InlineFields -Fields @(
            ((Get-GameText 'Kampfmenue.Gegnerstufe0') -f $evaluation.LevelModifierPercent)
            ((Get-GameText 'Kampfmenue.Gegnerstarke0') -f $evaluation.StrengthModifierPercent)
        )
        Show-InlineFields -Fields @(
            ((Get-GameText 'Kampfmenue.Restgesundheit0') -f $evaluation.HealthModifierPercent)
            ((Get-GameText 'Kampfmenue.Fahigkeiten0') -f $evaluation.AbilityModifierPercent)
            ((Get-GameText 'Kampfmenue.HalteEffizienz0') -f $evaluation.StationModifierPercent)
        )
        Write-GameMessage ((Get-GameText 'Kampfmenue.Gesamtfaktor0') -f $evaluation.MultiplierPercent)
    }
    Write-GameMessage ''
    Wait-GameConfirmation (Get-GameText 'Kampfmenue.ZumDepotEnter')
}


