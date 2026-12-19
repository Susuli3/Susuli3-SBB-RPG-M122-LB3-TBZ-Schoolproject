#requires -Version 7.6
# Kampfabschluss und Anzeige der Belohnungen.

# Complete-BattleWithSummary: Eine sichtbare Ergebnisansicht verhindert,
# dass Siegesmeldungen beim automatischen Depot-Wechsel verschwinden.
# End-Battle bleibt die einzige Funktion, die Belohnungen/Strafen vergibt.
function Complete-BattleWithSummary($Game) {
    $moneyBefore = [int]$Game.Player.Money
    $xpBefore = [int]$Game.XP
    $levelBefore = [int]$Game.Level

    Clear-ScreenSafe
    $resultScene = if ($Game.Battle.Enemy.HP -le 0) { 'Sieg' } else { 'Niederlage' }
    Show-SceneHeader (Get-GameText 'Kampfmenue.Kampfergebnis') $resultScene
    End-Battle $Game

    $moneyDifference = [int]$Game.Player.Money - $moneyBefore
    $xpDifference = [int]$Game.XP - $xpBefore
    Say ''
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
        Say ((Get-GameText 'Kampfmenue.NeueStufeErreicht0') -f $Game.Level)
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
        Say ((Get-GameText 'Kampfmenue.Gesamtfaktor0') -f $evaluation.MultiplierPercent)
    }
    Say ''
    Pause-Info (Get-GameText 'Kampfmenue.ZumDepotEnter')
}


