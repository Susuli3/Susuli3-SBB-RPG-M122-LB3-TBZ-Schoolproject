#requires -Version 7.6
# Depot-Informationen und Bestandsansicht.

# Selten benötigte Informationen müssen nicht das Hauptmenü überladen.
function Show-DepotInformationMenu($Game) {
    while ($true) {
        Clear-ScreenSafe
        Show-Section (Get-GameText 'DepotHub.DepotWeitereInformationen')
        Show-MenuOption '1' (Get-GameText 'DepotHub.ZugstatusUndStreckeAlleWerte')
        Show-MenuOption '2' (Get-GameText 'DepotHub.InventarUndPersonalErklarungen')
        Show-MenuOption '3' (Get-GameText 'DepotHub.FortschrittUndReputation')
        Show-MenuOption 'S' (Get-GameText 'DepotHub.AnderenSpielstandAuswahlen')
        Show-MenuOption '0' (Get-GameText 'DepotHub.ZuruckZumDepot')
        $choice = Read-Choice (Get-GameText 'DepotHub.Informationen')
        switch ($choice) {
            '1' {
                Clear-ScreenSafe
                Show-Section (Get-GameText 'DepotHub.ZugstatusUndStrecke')
                Show-Train $Game.Player
                Show-Stage $Game
                Wait-GameConfirmation
            }
            '2' {
                Clear-ScreenSafe
                Show-Section (Get-GameText 'DepotHub.InventarUndPersonal')
                Write-GameMessage (Get-GameText 'DepotHub.WagenInDeinemZugOderImLager')
                Write-GameMessage (Get-GameText 'DepotHub.UpgradesDauerhafteEffekteKeineVerwendbarenGegenstande')
                Write-GameMessage (Get-GameText 'DepotHub.FahigkeitenKommenAutomatischVonMontierten12')
                Write-GameMessage ((Get-GameText 'DepotHub.Billetkontrolleur0EinEinsatzProAbschnitt') -f $Game.Player.Inspector)
                Write-GameMessage ((Get-GameText 'DepotHub.MarktNachschub0Marktberuhigung1') -f
                    $Game.Economy.CoolingSingle, $Game.Economy.CoolingAll)
                Write-GameMessage (Get-GameText 'DepotHub.LieferantenvertrageUnterShopLieferanten')
                Wait-GameConfirmation
            }
            '3' {
                Clear-ScreenSafe
                Show-Section (Get-GameText 'DepotHub.Fortschritt')
                Show-InlineFields -Fields @(
                    ((Get-GameText 'DepotHub.Stufe0') -f $Game.Level)
                    ((Get-GameText 'DepotHub.Xp01') -f $Game.XP, ([int]$Game.Level * 50))
                    ((Get-GameText 'DepotHub.Siege0') -f $Game.Wins)
                    ((Get-GameText 'DepotHub.Niederlagen0') -f $Game.Losses)
                    ((Get-GameText 'DepotHub.Reputation0100') -f $Game.Reputation)
                    ((Get-GameText 'DepotHub.Region0') -f $Game.Region)
                )
                Show-RecentLog $Game
                Wait-GameConfirmation
            }
            'S' { Save-Game $Game; return 'S' }
            '0' { return }
            default { Write-GameMessage (Get-GameText 'DepotHub.BitteEineAngezeigteTasteEingeben'); Wait-GameConfirmation }
        }
    }
}
