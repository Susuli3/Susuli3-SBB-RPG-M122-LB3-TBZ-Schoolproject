#requires -Version 7.6
# Die sichtbaren Tasten und ihre internen Aktionsnamen werden gemeinsam definiert.
# Nur die Auswahl wird hier verarbeitet; Kampfregeln und Spielwerte bleiben getrennt.
function Get-BattleMenu($Game, [string]$Mode) {
    $player = $Game.Player
    switch ($Mode) {
        'Basic' {
            $foodText = if ($player.Food -gt 0) {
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
            } elseif (Can-Inspect $Game $player) {
                Get-GameText 'Kampfmenue.BilletkontrolleurBereitsEingesetztOderAmBahnhof'
            } else { Get-GameText 'Kampfmenue.BilletkontrolleurBereit' }
            $stationText = if (-not $Game.StationUnlocked) {
                Get-GameText 'Kampfmenue.BahnhofJokerGesperrt'
            } elseif (Can-Use-Station $Game) {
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
function Read-BattleAction($Game) {
    $menuMode = 'Basic'
    while ($true) {
        Clear-ScreenSafe
        Show-Section ((Get-GameText 'Kampfmenue.KampfRunde') + $Game.Battle.Turn)
        Show-Stage $Game
        Show-BattleSummary $Game (Get-RegionalEnemyAttackPercentage $Game)
        Show-BattleLogs $Game
        Say ''
        switch ($menuMode) {
            'Basic' {
                if ($Game.Wins -eq 0 -and $Game.Battle.Turn -eq 1) {
                    Say (Get-GameText 'Kampfmenue.TippMit1AngreifenHOffnetDas')
                }
                Show-Subsection (Get-GameText 'Kampfmenue.DeinZugGrundaktionen')
            }
            'Special' {
                Show-Subsection (Get-GameText 'Kampfmenue.Spezialaktionen')
                Say (Get-GameText 'Kampfmenue.GultigeAktionenVerbrauchenEinenZugDerVersuch')
            }
            'Station' { Show-Subsection (Get-GameText 'Kampfmenue.BahnhofJoker') }
        }
        $menu = Get-BattleMenu $Game $menuMode
        $labels = [ordered]@{}
        foreach ($key in $menu.Keys) { $labels[$key] = $menu[$key].Text }
        Show-MenuGrid $labels
        Say ''
        $selection = Read-Choice (Get-GameText 'Kampfmenue.Aktion')
        if (-not $menu.Contains($selection)) {
            Say (Get-GameText 'Kampfmenue.UngultigeEingabeKeinZugVerbraucht')
            Pause-Info
            continue
        }
        $action = $menu[$selection].Action
        switch ($action) {
            'Special' { $menuMode = 'Special' }
            'Station' {
                $stationReason = Can-Use-Station $Game
                if ($stationReason) { Say $stationReason; Pause-Info }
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
                $answer = Read-Choice (Get-GameText 'Kampfmenue.WagenauswahlAbbrechen')
                if ($answer -ne '0') {
                    $wagonNumber = 0
                    if ([int]::TryParse($answer, [ref]$wagonNumber) -and $wagonNumber -gt 0 -and
                        $wagonNumber -le @($Game.Player.Wagons).Count -and $Game.Player.Wagons[$wagonNumber - 1].Derailed) {
                        return [pscustomobject]@{ Action = $action; WagonIndex = $wagonNumber - 1 }
                    }
                    Say (Get-GameText 'BahnhofJoker.UngultigerAktiverWagen')
                    Pause-Info
                }
            }
            'Retreat' {
                $confirmation = Read-Choice (Get-GameText 'Kampfmenue.RueckzugBestaetigen')
                if ($confirmation -in @('J','JA')) { return [pscustomobject]@{ Action = $action; WagonIndex = -1 } }
            }
            default { return [pscustomobject]@{ Action = $action; WagonIndex = -1 } }
        }
    }
}
