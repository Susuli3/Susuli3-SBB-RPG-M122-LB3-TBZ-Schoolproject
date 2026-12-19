#requires -Version 7.6
# Fahrten, regionale Freischaltungen und Kampfbeginn.

function Start-JourneyLoop($Game) {
    while ($true) {
        Clear-ScreenSafe
        Show-SceneHeader (Get-GameText 'Hauptmenue.FahrtenUndKampfe') 'Fahrten'
        Show-QuickTrainSummary $Game.Player
        Show-Stage $Game
        Write-GameMessage ''
        Show-MenuGrid ([ordered]@{
            '1' = (Get-GameText 'Hauptmenue.AktuelleStreckeNachstenKampfBeginnenFortsetzen')
            'W' = (Get-GameText 'Weltkarte.Menue')
            '2' = (Get-GameText 'Hauptmenue.ZufallsfahrtStreckeNeuLadenApiZuerstOffline')
            '3' = (Get-GameText 'Hauptmenue.OfflineTeststreckeLaden')
            '4' = (Get-GameText 'Hauptmenue.FahrplanMitAllenHaltenAnzeigen')
            '5' = ((Get-GameText 'Hauptmenue.RegionalerFortschritt') + $Game.Region)
            '6' = (Get-GameText 'Hauptmenue.BosszugAufAktuellerStreckeHerausfordern')
            'H' = (Get-GameText 'Hauptmenue.SpielhandbuchFahrten')
            '0' = (Get-GameText 'Hauptmenue.ZuruckZumDepot')
        })
        Write-GameMessage ''
        $choice = Read-Choice (Get-GameText 'Hauptmenue.Fahrt')
        switch ($choice) {
            '1' {
                if ($Game.Player.HP -le 0 -or
                    @($Game.Player.Wagons | Where-Object { -not $_.Derailed -and
                        $_.Kind -in @('First', 'Second') }).Count -eq 0) {
                    Write-GameMessage (Get-GameText 'Hauptmenue.DerZugIstFahrunfahigZuerstDenDepot')
                    Wait-GameConfirmation
                    return
                }
                if (-not $Game.InRun) {
                    $Game.StageIndex = 0
                    $Game.InRun = $true
                    $Game.Ending = ''
                }
                Start-Battle $Game
                $battleResult = Start-BattleLoop $Game
                if ($battleResult -eq 'Q') {
                    # Spieler hat den Kampf gespeichert und verlassen.
                    return 'Q'
                }
                return
            }
            'W' { Show-WorldMapPlanner $Game }
            '2' {
                $Game.Route = Add-ConfiguredFormation (Get-Route ([bool]$script:OfflineMode))
                $Game.StageIndex = 0
                $Game.InRun = $false
                $Game.Ending = ''
                $message = (Get-GameText 'Hauptmenue.RouteNeuGeladenQuelle') + (Get-RouteSourceLabel $Game.Route) + '.'
                Add-GameLog $Game $message
                Save-Game $Game
                Write-GameMessage $message
                Wait-GameConfirmation
            }
            '3' {
                $Game.Route = Get-OfflineRoute
                $Game.StageIndex = 0
                $Game.InRun = $false
                $Game.Ending = ''
                Add-GameLog $Game (Get-GameText 'Hauptmenue.OfflineTeststreckeGeladen')
                Save-Game $Game
                Write-GameMessage (Get-GameText 'Hauptmenue.OfflineTeststreckeGeladen')
                Wait-GameConfirmation
            }
            '4' {
                Clear-ScreenSafe
                Show-Section (Get-GameText 'Hauptmenue.Fahrplan')
                Show-JourneyStopList $Game.Route
                Wait-GameConfirmation
            }
            '5' {
                do {
                    Clear-ScreenSafe
                    Show-Section (Get-GameText 'Hauptmenue.RegionenFreischaltungen')
                    $regions = @(Get-RegionCatalog)
                    for ($regionIndex=0; $regionIndex -lt $regions.Count; $regionIndex++) {
                        $region = $regions[$regionIndex]
                        Show-MenuOption ([string]($regionIndex+1)) (
                            (Get-GameText 'Hauptmenue.0AbStufe1Ruf2') -f $region.Name,
                            $region.MinimumLevel, $region.MinimumReputation
                        )
                    }
                    Write-GameMessage (Get-GameText 'Hauptmenue.NeueRegionenBenotigenStufeReputationUndDen')
                    Write-GameMessage (Get-GameText 'Hauptmenue.DieAuswahlVerandertZunachstNurRegionaleBegegnungen')
                    Write-GameMessage (Get-GameText 'Hauptmenue.WeltkarteHinweis')
                    Show-MenuOption 'H' (Get-GameText 'Hauptmenue.Spielhandbuch')
                    Show-MenuOption '0' 'Zurück'
                    $answer = Read-Choice (Get-GameText 'Hauptmenue.RegionWahlen')
                    if ($answer -eq 'H') { Show-GameHelp 'Regionen' }
                } while ($answer -eq 'H')
                if ($answer -eq '0') { continue }
                $index = ConvertTo-SelectionIndex -Text $answer -Count $regions.Count
                if ($index -ge 0 -and $index -lt $regions.Count -and
                    (Select-GameRegion $Game $regions[$index].Id)) {
                    Write-GameMessage ((Get-GameText 'Hauptmenue.RegionFreigeschaltet') + $Game.Region)
                    Save-Game $Game
                }
                else { Write-GameMessage (Get-GameText 'Hauptmenue.RegionNochGesperrtOderUngultigeEingabe') }
                Wait-GameConfirmation
            }
            '6' {
                if (-not (Get-BossUnlocked $Game)) {
                    Write-GameMessage (Get-GameText 'Hauptmenue.BosszugErstAbStufe2UndMindestens')
                    Wait-GameConfirmation
                    continue
                }
                if ($null -ne $Game.Battle) {
                    Write-GameMessage (Get-GameText 'Hauptmenue.LaufendenKampfZuerstAbschliessen')
                    Wait-GameConfirmation
                    continue
                }
                $Game.NextBattleBoss = $true
                if (-not $Game.InRun) {
                    $Game.InRun = $true
                    $Game.StageIndex = 0
                }
                Start-Battle $Game
                $battleResult = Start-BattleLoop $Game
                if ($battleResult -eq 'Q') { return 'Q' }
                return
            }
            'H' { Show-GameHelp 'Fahrten' }
            '0' { return }
            default { Write-GameMessage (Get-GameText 'Hauptmenue.UngultigeEingabe'); Wait-GameConfirmation }
        }
    }
}
