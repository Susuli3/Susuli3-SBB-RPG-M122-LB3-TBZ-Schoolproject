#requires -Version 7.6
<#
DepotHub.ps1 - Depot als zentrale Spielumgebung.

Nach dem Laden befindet sich der Spieler im Depot, NICHT im Shop.
Der Zug bleibt in allen Depot-Unteransichten sichtbar. Der Builder verwaltet
montierte und gekaufte (noch nicht montierte) Wagen getrennt.

Die Rueckgabe von Start-DepotLoop steuert den Launcher:
  'F' = Fahrtmenue, 'S' = anderen Spielstand waehlen,
  'Q' = zum Titelbildschirm zurueck.
#>

# Das Depot ist die zentrale Rückkehrschleife. Fahrt- und Speicherwechsel bleiben Aufgaben der Sitzungskoordination.
function Start-DepotLoop($Game) {
    [void](Update-SaveSchema $Game)
    if (-not $Game.TutorialSeen -or $script:Prefs.Replay) {
        Show-FirstJourneyGuide $Game
        if ($script:Prefs.Replay) { $script:Prefs.Replay = $false; Save-JrpgPreferences }
    }
    while ($true) {
        [void](Update-SaveSchema $Game)
        Clear-ScreenSafe
        Show-SceneHeader (Get-GameText 'DepotHub.DepotDeinAusgangspunkt') 'Depot'
        Show-QuickTrainSummary $Game.Player
        $nextLevelXP = [int]$Game.Level * 50
        Write-GameMessage ((Get-GameText 'DepotHub.Stufe0Xp12Siege3') -f
            $Game.Level, $Game.XP, $nextLevelXP, $Game.Wins)
        Write-GameMessage ''
        if ($Game.Player.HP -le 0) {
            Write-GameMessage (Get-GameText 'DepotHub.NachsterSchritt4ServiceDeinZugMuss')
        }
        elseif ($Game.Wins -eq 0) {
            Write-GameMessage (Get-GameText 'DepotHub.NachsterSchritt1ErsteFahrtStarten')
        }
        else {
            Write-GameMessage (Get-GameText 'DepotHub.TippFahrtStartenOderWagenImShop')
        }
        Write-GameMessage ''
        Show-MenuGrid ([ordered]@{
            '1' = (Get-GameText 'DepotHub.FahrtStartenKampfFortsetzen')
            '2' = (Get-GameText 'DepotHub.ZugVerwaltenWagenMontierenAbstellen')
            '3' = (Get-GameText 'DepotHub.ShopWagenUndVerbesserungen')
            '4' = (Get-GameText 'DepotHub.ServiceKostenlosReparieren')
            '5' = (Get-GameText 'DepotHub.WeitereInformationenStatusInventarSpielstand')
            'H' = (Get-GameText 'DepotHub.SpielhandbuchDepot')
            '0' = (Get-GameText 'DepotHub.ZumTitelbildschirm')
        })
        Write-GameMessage ''
        $choice = Read-Choice (Get-GameText 'DepotHub.Depot')
        switch ($choice) {
            '1' { return 'F' }
            '2' { Start-BuilderLoop $Game }
            '3' { Start-ShopLoop $Game }
            '4' { Start-ServiceLoop $Game }
            '5' {
                if ((Show-DepotInformationMenu $Game) -eq 'S') { return 'S' }
            }
            'H' { Show-GameHelp 'Depot' }
            '0' { Save-Game $Game; return 'Q' }
            default { Write-GameMessage (Get-GameText 'DepotHub.BitteEineAngezeigteTasteEingeben'); Wait-GameConfirmation }
        }
    }
}

