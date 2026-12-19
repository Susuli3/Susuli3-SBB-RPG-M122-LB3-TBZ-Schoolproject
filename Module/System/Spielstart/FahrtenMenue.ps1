#requires -Version 7.6
# Fahrten, regionale Freischaltungen und Kampfbeginn.

function Start-JourneyLoop($Game) {
    while ($true) {
        Clear-ScreenSafe

        $progress = $Game.Route.JourneyProgress
        # Die bevorzugte Karte steht zuerst. Die andere bleibt erreichbar.
        $preferredMap = if ($script:Prefs.Map -eq 'Zuletzt benutzt') { $script:Prefs.LastMap } else { $script:Prefs.Map }
        $preferAtlas = $preferredMap -eq 'Kantonsatlas'
        $overviewLabel = Get-GameText 'Weltkarte.Menue'
        $atlasLabel = 'Kantonsatlas · Städte und Bahnhöfe'
        $importDirectory = Join-Path $PSScriptRoot '../../Strecke/Daten/Import'
        $imports = @(Get-ChildItem -LiteralPath $importDirectory -Filter '*.railml' -File)
        Show-JrpgScreen 'Fahrten' @{
            Title = Get-GameText 'Hauptmenue.FahrtenUndKampfe'
            Player = $Game.Player
            Game = $Game
            Progress = if ($progress -and $script:Prefs.Countdown -eq 'Ein') {
                $next = $Game.Route.JourneyStops[$progress.NextStopIndex].Name
                if ($progress.StationWindowTurn) { "Bahnhofhalt · danach Richtung $next" }
                else { "Weiter nach $next · noch $($progress.TurnsToNextStop) Runden bis zum Halt" }
            }
            Continue = if ($Game.RouteCompleted) { 'Nächste Fahrt planen' }
                elseif ($progress) { 'Fahrt fortsetzen · nächste Zugbegegnung' }
                else { Get-GameText 'Hauptmenue.AktuelleStreckeNachstenKampfBeginnenFortsetzen' }
            Map = if ($preferAtlas) { $atlasLabel } else { $overviewLabel }
            Atlas = if ($preferAtlas) { $overviewLabel } else { $atlasLabel }
            Missions = 'Fahrtenbuch · Bahnpost'
            Random = Get-GameText 'Hauptmenue.ZufallsfahrtStreckeNeuLadenApiZuerstOffline'
            Stops = Get-GameText 'Hauptmenue.FahrplanMitAllenHaltenAnzeigen'
            Region = (Get-GameText 'Hauptmenue.RegionalerFortschritt') + $Game.Region
            Boss = Get-GameText 'Hauptmenue.BosszugAufAktuellerStreckeHerausfordern'
            HasImport = $imports.Count
            Import = 'Lokaler Fahrplan · railML'
            Help = Get-GameText 'Hauptmenue.SpielhandbuchFahrten'
            Back = Get-GameText 'Hauptmenue.ZuruckZumDepot'
        }
        $choice = Read-Choice (Get-GameText 'Hauptmenue.Fahrt')
        switch ($choice) {
            '1' {
                if ($Game.RouteCompleted) { Show-WorldMapPlanner $Game; continue }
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
            'A' { Show-WorldMapPlanner $Game -Atlas:(-not $preferAtlas) }
            'M' { Show-JourneyLetters $Game }
            'R' { if ($imports.Count) { Show-LocalTimetable $Game $imports } }
            '2' { Show-WorldMapPlanner $Game -Random }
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
                    Write-GameMessage 'Die Zielregion wird durch die nächste Fahrt bestimmt.'
                    Write-GameMessage (Get-GameText 'Hauptmenue.WeltkarteHinweis')
                    Show-MenuOption 'H' (Get-GameText 'Hauptmenue.Spielhandbuch')
                    Show-MenuOption '0' 'Zurück'
                    $answer = Read-Choice (Get-GameText 'Hauptmenue.RegionWahlen')
                    if ($answer -eq 'H') { Show-GameHelp 'Regionen' }
                } while ($answer -eq 'H')
                if ($answer -eq '0') { continue }
                $index = ConvertTo-SelectionIndex -Text $answer -Count $regions.Count
                if ($index -ge 0 -and $index -lt $regions.Count -and
                    (Test-RegionAccess $Game $regions[$index].Id)) {
                    Write-GameMessage ('Freigeschaltet · ' + $regions[$index].Name + ' · Ziel auf Weltkarte wählen.')
                }
                else { Write-GameMessage (Get-GameText 'Hauptmenue.RegionNochGesperrtOderUngultigeEingabe') }
                Wait-GameConfirmation
            }
            '6' {
                if ($Game.RouteCompleted) { Show-WorldMapPlanner $Game; continue }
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
                if ($Game.Player.HP -le 0 -or -not @($Game.Player.Wagons | Where-Object { -not $_.Derailed -and $_.Kind -in @('First','Second') }).Count) {
                    Write-GameMessage (Get-GameText 'Hauptmenue.DerZugIstFahrunfahigZuerstDenDepot')
                    Wait-GameConfirmation
                    return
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


function Show-JourneyLetters($Game) {
    $letters = @(Get-JourneyLetters $Game)
    $active = $letters | Where-Object Active | Select-Object -First 1
    $message = if ($active) { $active.Text } else { 'Alle vier Briefe sind zugestellt. Danke für deinen Einsatz!' }
    while ($true) {
        Clear-ScreenSafe
        Show-JrpgScreen 'Fahrtenbuch' @{
            Title = 'BAHNPOST · FAHRTENBUCH'
            Letter = $message
            Entries = $letters
            Back = 'Zurück zu den Fahrten'
        }
        $key = Read-Choice 'Brief öffnen'
        if ($key -eq '0') { return }
        $selected = $letters | Where-Object Key -eq $key | Select-Object -First 1
        if ($selected) { $message = $selected.Text }
    }
}
