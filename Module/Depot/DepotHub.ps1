#requires -Version 7.6
<#
DepotHub.ps1 - Depot als zentrale Spielumgebung.

Nach dem Laden befindet sich der Spieler im Depot, NICHT im Shop.
Der Zug bleibt in allen Depot-Unteransichten sichtbar. Der Builder verwaltet
montierte und gekaufte (noch nicht montierte) Wagen getrennt.

Die Rueckgabe von Depot-Loop steuert den Launcher:
  'F' = Fahrtmenue, 'S' = anderen Spielstand waehlen,
  'Q' = zum Titelbildschirm zurueck.
#>

function Depot-Loop($Game) {
    [void](Update-SaveSchema $Game)
    if (-not $Game.TutorialSeen) { Show-FirstJourneyGuide $Game }
    while ($true) {
        [void](Update-SaveSchema $Game)
        Clear-ScreenSafe
        Show-Section (Get-GameText 'DepotHub.DepotDeinAusgangspunkt')
        Show-QuickTrainSummary $Game.Player
        $nextLevelXP = [int]$Game.Level * 50
        Say ((Get-GameText 'DepotHub.Stufe0Xp12Siege3') -f
            $Game.Level, $Game.XP, $nextLevelXP, $Game.Wins)
        Say ''
        if ($Game.Player.HP -le 0) {
            Say (Get-GameText 'DepotHub.NachsterSchritt4ServiceDeinZugMuss')
        }
        elseif ($Game.Wins -eq 0) {
            Say (Get-GameText 'DepotHub.NachsterSchritt1ErsteFahrtStarten')
        }
        else {
            Say (Get-GameText 'DepotHub.TippFahrtStartenOderWagenImShop')
        }
        Say ''
        Show-MenuOption '1' (Get-GameText 'DepotHub.FahrtStartenKampfFortsetzen')
        Show-MenuOption '2' (Get-GameText 'DepotHub.ZugVerwaltenWagenMontierenAbstellen')
        Show-MenuOption '3' (Get-GameText 'DepotHub.ShopWagenUndVerbesserungen')
        Show-MenuOption '4' (Get-GameText 'DepotHub.ServiceKostenlosReparieren')
        Show-MenuOption '5' (Get-GameText 'DepotHub.WeitereInformationenStatusInventarSpielstand')
        Show-MenuOption 'H' (Get-GameText 'DepotHub.SpielhandbuchDepot')
        Show-MenuOption '0' (Get-GameText 'DepotHub.ZumTitelbildschirm')
        Say ''
        $choice = Read-Choice (Get-GameText 'DepotHub.Depot')
        switch ($choice) {
            '1' { return 'F' }
            '2' { Builder-Loop $Game }
            '3' { Shop-Loop $Game }
            '4' { Service-Loop $Game }
            '5' {
                if ((Depot-InformationMenu $Game) -eq 'S') { return 'S' }
            }
            'H' { Show-GameHelp 'Depot' }
            '0' { Save-Game $Game; return 'Q' }
            default { Say (Get-GameText 'DepotHub.BitteEineAngezeigteTasteEingeben'); Pause-Info }
        }
    }
}

