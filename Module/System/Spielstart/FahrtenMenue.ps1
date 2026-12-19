#requires -Version 7.6
# Fahrten, regionale Freischaltungen und Kampfbeginn.

function Journey-Loop($Game) {
    while ($true) {
        Clear-ScreenSafe
        Show-Section (Get-GameText 'Hauptmenue.FahrtenUndKampfe')
        Show-DepotTrainSummary $Game.Player
        Show-Stage $Game
        Say ''
        Show-MenuOption '1' (Get-GameText 'Hauptmenue.AktuelleStreckeNachstenKampfBeginnenFortsetzen')
        Show-MenuOption '2' (Get-GameText 'Hauptmenue.ZufallsfahrtStreckeNeuLadenApiZuerstOffline')
        Show-MenuOption '3' (Get-GameText 'Hauptmenue.OfflineTeststreckeLaden')
        Show-MenuOption '4' (Get-GameText 'Hauptmenue.FahrplanMitAllenHaltenAnzeigen')
        Show-MenuOption '5' ((Get-GameText 'Hauptmenue.RegionalerFortschritt') + $Game.Region)
        Show-MenuOption '6' (Get-GameText 'Hauptmenue.BosszugAufAktuellerStreckeHerausfordern')
        Show-MenuOption 'H' (Get-GameText 'Hauptmenue.SpielhandbuchFahrten')
        Show-MenuOption '0' (Get-GameText 'Hauptmenue.ZuruckZumDepot')
        Say ''
        $choice = Read-Choice (Get-GameText 'Hauptmenue.Fahrt')
        switch ($choice) {
            '1' {
                if ($Game.Player.HP -le 0 -or
                    @($Game.Player.Wagons | Where-Object { -not $_.Derailed -and
                        $_.Kind -in @('First', 'Second') }).Count -eq 0) {
                    Say (Get-GameText 'Hauptmenue.DerZugIstFahrunfahigZuerstDenDepot')
                    Pause-Info
                    return
                }
                if (-not $Game.InRun) {
                    $Game.StageIndex = 0
                    $Game.InRun = $true
                    $Game.Ending = ''
                }
                Begin-Battle $Game
                $battleResult = Battle-Loop $Game
                if ($battleResult -eq 'Q') {
                    # Spieler hat den Kampf gespeichert und verlassen.
                    return 'Q'
                }
                return
            }
            '2' {
                $Game.Route = Add-ConfiguredFormation (Get-Route ([bool]$script:OfflineMode))
                $Game.StageIndex = 0
                $Game.InRun = $false
                $Game.Ending = ''
                $message = (Get-GameText 'Hauptmenue.RouteNeuGeladenQuelle') + (Get-RouteSourceLabel $Game.Route) + '.'
                Add-GameLog $Game $message
                Save-Game $Game
                Say $message
                Pause-Info
            }
            '3' {
                $Game.Route = Offline-Route
                $Game.StageIndex = 0
                $Game.InRun = $false
                $Game.Ending = ''
                Add-GameLog $Game (Get-GameText 'Hauptmenue.OfflineTeststreckeGeladen')
                Save-Game $Game
                Say (Get-GameText 'Hauptmenue.OfflineTeststreckeGeladen')
                Pause-Info
            }
            '4' {
                Clear-ScreenSafe
                Show-Section (Get-GameText 'Hauptmenue.Fahrplan')
                Show-JourneyStopList $Game.Route
                Pause-Info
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
                    Say (Get-GameText 'Hauptmenue.NeueRegionenBenotigenStufeReputationUndDen')
                    Say (Get-GameText 'Hauptmenue.DieAuswahlVerandertZunachstNurRegionaleBegegnungen')
                    Say (Get-GameText 'Hauptmenue.EineGeografischeWeltkarteWirdSpaterEingebaut')
                    Show-MenuOption 'H' (Get-GameText 'Hauptmenue.Spielhandbuch')
                    $answer = Read-Choice (Get-GameText 'Hauptmenue.RegionWahlen')
                    if ($answer -eq 'H') { Show-GameHelp 'Regionen' }
                } while ($answer -eq 'H')
                $index = -1
                if ($answer -match '^\d+$') { $index = [int]$answer - 1 }
                if ($index -ge 0 -and $index -lt $regions.Count -and
                    (Select-GameRegion $Game $regions[$index].Id)) {
                    Say ((Get-GameText 'Hauptmenue.RegionFreigeschaltet') + $Game.Region)
                    Save-Game $Game
                }
                else { Say (Get-GameText 'Hauptmenue.RegionNochGesperrtOderUngultigeEingabe') }
                Pause-Info
            }
            '6' {
                if (-not (Get-BossUnlocked $Game)) {
                    Say (Get-GameText 'Hauptmenue.BosszugErstAbStufe2UndMindestens')
                    Pause-Info
                    continue
                }
                if ($null -ne $Game.Battle) {
                    Say (Get-GameText 'Hauptmenue.LaufendenKampfZuerstAbschliessen')
                    Pause-Info
                    continue
                }
                $Game.NextBattleBoss = $true
                if (-not $Game.InRun) {
                    $Game.InRun = $true
                    $Game.StageIndex = 0
                }
                Begin-Battle $Game
                $battleResult = Battle-Loop $Game
                if ($battleResult -eq 'Q') { return 'Q' }
                return
            }
            'H' { Show-GameHelp 'Fahrten' }
            '0' { return }
            default { Say (Get-GameText 'Hauptmenue.UngultigeEingabe'); Pause-Info }
        }
    }
}
