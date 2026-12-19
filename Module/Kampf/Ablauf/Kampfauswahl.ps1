#requires -Version 7.6
# Die sichtbaren Tasten und ihre internen Aktionsnamen werden gemeinsam definiert.
# Nur die Auswahl wird hier verarbeitet; Kampfregeln und Spielwerte bleiben getrennt.
function Get-BattleMenu($Game, [string]$Mode) {
    $player = $Game.Player
    switch ($Mode) {
        'Basic' {
            $foodText = if ($player.HealingCooldown -gt 0) { 'Restaurant · eine Runde Abklingzeit' }
            elseif ($player.Food -gt 0) {
                (Get-GameText 'Kampfmenue.Essen20HpVorhanden0') -f $player.Food
            } else { Get-GameText 'Visual.KeinEssen' }
            return [ordered]@{
                '1' = @{ Action = 'Attack'; Text = (Get-GameText 'Kampfmenue.AngreifenKeineEnergie') }
                '2' = @{ Action = 'Defend'; Text = (Get-GameText 'Kampfmenue.VerteidigenNachsterTrefferHalbiert') }
                '3' = @{ Action = 'Eat'; Text = $foodText }
                '4' = @{ Action = 'Special'; Text = (Get-GameText 'Kampfmenue.WeitereAktionenWagenfahigkeitenKontrolleBahnhof') }
                '5' = @{ Action = 'Details'; Text = (Get-GameText 'Kampfmenue.ZugUndGegnerImDetailAnsehen') }
                '6' = @{ Action = 'SaveExit'; Text = (Get-GameText 'Kampfmenue.KampfSpeichernUndVerlassen') }
                'H' = @{ Action = 'Help'; Text = (Get-GameText 'Kampfmenue.SpielhandbuchKampfOhneZugverbrauch') }
                '0' = @{ Action = 'Retreat'; Text = (Get-GameText 'Kampfmenue.RuckzugKampfAufgeben') }
            }
        }
        'Special' {
            $inspectionText = if (-not $player.Inspector) {
                Get-GameText 'Kampfmenue.BilletkontrolleurNichtVorhanden'
            } elseif (Get-TicketInspectionBlockReason $Game $player) {
                Get-GameText 'Kampfmenue.BilletkontrolleurBereitsEingesetztOderAmBahnhof'
            } else { Get-GameText 'Kampfmenue.BilletkontrolleurBereit' }
            $stationText = if (-not $Game.StationUnlocked) {
                Get-GameText 'Kampfmenue.BahnhofJokerGesperrt'
            } elseif (Get-StationBlockReason $Game) {
                Get-GameText 'Kampfmenue.BahnhofJokerNochNichtBereit'
            } else { Get-GameText 'Kampfmenue.BahnhofJokerBereit' }
            return [ordered]@{
                '1' = @{ Action = 'Inspect'; Text = $inspectionText }
                '2' = @{ Action = 'Chaos'; Text = (Get-GameText 'Kampfmenue.Klassenchaos15UngultigeBilletteGegnerische1Klasse') }
                '3' = @{ Action = 'VIP'; Text = (Get-GameText 'Kampfmenue.VipSponsoring20UmklassierungEigene2Klasse') }
                '4' = @{ Action = 'Station'; Text = $stationText }
                'H' = @{ Action = 'Help'; Text = (Get-GameText 'Hauptmenue.Spielhandbuch') }
                '0' = @{ Action = 'Back'; Text = (Get-GameText 'Kampfmenue.ZuruckZumKampf') }
            }
        }
        'Station' {
            return [ordered]@{
                '1' = @{ Action = 'StationPassengers'; Text = (Get-GameText 'Kampfmenue.PassagiereAufnehmen12Bis125ProWagen') }
                '2' = @{ Action = 'StationRepair'; Text = (Get-GameText 'Kampfmenue.EntgleistenWagenSchrittweiseWiederAnhangen') }
                'H' = @{ Action = 'Help'; Text = (Get-GameText 'Hauptmenue.Spielhandbuch') }
                '0' = @{ Action = 'Back'; Text = (Get-GameText 'Kampfmenue.ZuruckZumKampf') }
            }
        }
    }
}

# Alle drei Menüs verwenden dieselbe Kampfansicht. Nur das Aktionsfeld wechselt.
# Die Auswahlauflösung hält interne Aktionsnamen stabil, auch wenn die Menüpositionen wechseln.
function Read-BattleAction($Game) {
    $menuMode = 'Basic'
    while ($true) {
        $cars = [Math]::Max(@($Game.Player.Wagons).Count, @($Game.Battle.Enemy.Wagons).Count)
        Clear-ScreenSafe -BattleCars $cars
        $pressure = if ($Game.Battle.Turn -gt 12) { ' · Langkampf +' + [Math]::Min(150,10 * ($Game.Battle.Turn - 12)) + '%' } else { '' }
        Show-Section ((Get-GameText 'Kampfmenue.KampfRunde') + $Game.Battle.Turn + $pressure)
        Show-Stage $Game
        Show-BattleSummary $Game (Get-RegionalEnemyAttackPercentage $Game)
        Show-BattleLogs $Game
        Write-GameMessage ''
        switch ($menuMode) {
            'Basic' {
                if ($Game.Wins -eq 0 -and $Game.Battle.Turn -eq 1) {
                    Write-GameMessage (Get-GameText 'Kampfmenue.TippMit1AngreifenHOffnetDas')
                }
                Show-Subsection (Get-GameText 'Kampfmenue.DeinZugGrundaktionen')
            }
            'Special' {
                Show-Subsection (Get-GameText 'Kampfmenue.Spezialaktionen')
                Write-GameMessage (Get-GameText 'Kampfmenue.GultigeAktionenVerbrauchenEinenZugDerVersuch')
            }
            'Station' { Show-Subsection (Get-GameText 'Kampfmenue.BahnhofJoker') }
        }
        $menu = Get-BattleMenu $Game $menuMode
        $labels = [ordered]@{}
        foreach ($key in $menu.Keys) { $labels[$key] = $menu[$key].Text }
        Show-MenuGrid $labels
        Write-GameMessage ''
        $selection = Read-Choice -Prompt (Get-GameText 'Kampfmenue.Aktion') -CancelKey 'ESC'
        if ($selection -eq 'ESC') {
            if ($menuMode -ne 'Basic') { $menuMode = if ($menuMode -eq 'Station') { 'Special' } else { 'Basic' }; continue }
            $pauseOptions = [ordered]@{ '0' = (Get-GameText 'Weltkarte.Fortsetzen') }
            if (($Game.Route.MapJourney -or $Game.Route.Source -eq 'OFFLINE / WELTKARTE') -and $null -ne $Game.Battle.Journey) {
                $pauseOptions['W'] = Get-GameText 'Weltkarte.Standort'
            }
            $pauseOptions['6'] = Get-GameText 'Kampfmenue.KampfSpeichernUndVerlassen'
            $pauseOptions['R'] = Get-GameText 'Kampfmenue.RuckzugKampfAufgeben'
            $pauseChoice = Read-MenuSelection -Options $pauseOptions -Prompt 'Pause'
            if ($pauseChoice -eq 'W' -and $pauseOptions.Contains('W')) {
                # Lesemodus ohne Zugverbrauch, Routenwechsel oder erneuten API-Aufruf.
                try {
                    $open = @(foreach ($region in Get-RegionCatalog) {
                        if (Test-RegionAccess $Game $region.Id) { $region.Id }
                    })
                    $map = Get-WorldMapNetwork
                    if (@($Game.Route.JourneyStops.Name | Where-Object { $_ -notin $map.Stations.Values.Name }).Count) {
                        $map = Get-WorldMapNetwork -Atlas
                    }
                    Show-WorldMapProgress $Game $map $open
                }
                catch {
                    Clear-ScreenSafe
                    Write-GameMessage (Get-GameText 'Weltkarte.Fehler')
                    Show-JourneyStopList $Game.Route
                    Wait-GameConfirmation
                }
                continue
            }
            if ($pauseChoice -eq '0') { continue }
            $selection = if ($pauseChoice -eq 'R') { '0' } else { $pauseChoice }
        }
        if (-not $menu.Contains($selection)) {
            Write-GameMessage (Get-GameText 'Kampfmenue.UngultigeEingabeKeinZugVerbraucht')
            Wait-GameConfirmation
            continue
        }
        $action = $menu[$selection].Action
        switch ($action) {
            'Special' { $menuMode = 'Special' }
            'Station' {
                $stationReason = Get-StationBlockReason $Game
                if ($stationReason) { Write-GameMessage $stationReason; Wait-GameConfirmation }
                else { $menuMode = 'Station' }
            }
            'Back' { $menuMode = if ($menuMode -eq 'Station') { 'Special' } else { 'Basic' } }
            'Help' {
                $helpTopic = switch ($menuMode) {
                    'Special' { 'Spezialaktionen' }
                    'Station' { 'Bahnhof' }
                    default { 'Kampf' }
                }
                Show-GameHelp $helpTopic
            }
            'StationRepair' {
                Show-WagonGrid $Game.Player
                $answer = Read-WagonSelection -Wagons @($Game.Player.Wagons) -Prompt 'Entgleisten Wagen wählen' -DerailedOnly
                if ($answer -ne '0') {
                    $wagonIndex = ConvertTo-SelectionIndex -Text $answer -Count @($Game.Player.Wagons).Count
                    if ($wagonIndex -ge 0 -and $Game.Player.Wagons[$wagonIndex].Derailed) {
                        return [pscustomobject]@{ Action = $action; WagonIndex = $wagonIndex }
                    }
                    Write-GameMessage (Get-GameText 'BahnhofJoker.UngultigerAktiverWagen')
                    Wait-GameConfirmation
                }
            }
            'Retreat' {
                if ($script:Prefs.Retreat -eq 'Aus' -or (Read-SafeConfirmation 'Kampf wirklich ohne Belohnung aufgeben?')) { return [pscustomobject]@{ Action = $action; WagonIndex = -1 } }
            }
            default { return [pscustomobject]@{ Action = $action; WagonIndex = -1 } }
        }
    }
}
