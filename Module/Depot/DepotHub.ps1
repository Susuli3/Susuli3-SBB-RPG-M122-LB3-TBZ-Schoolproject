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

function Show-OwnedWagons($Train) {
    Show-Subsection (Get-GameText 'DepotHub.WagenbestandNichtMontiert')
    if (@($Train.OwnedWagons).Count -eq 0) {
        Say (Get-GameText 'DepotHub.NochKeineAbmontiertenOderNeuGekauftenWagen')
        return
    }
    $number = 1
    foreach ($wagon in @($Train.OwnedWagons)) {
        Show-InlineFields -Fields @(
            ('[{0}] {1}' -f $number, (Get-WagonLabel $wagon))
            ((Get-GameText 'DepotHub.Passagiere01') -f $wagon.Passengers, $wagon.Capacity)
            ((Get-GameText 'DepotHub.WagenHp01') -f $wagon.HP, (Get-WagonMaximumHP $wagon))
        )
        $number++
    }
}

function Builder-Loop($Game) {
    while ($true) {
        Clear-ScreenSafe
        Show-Section (Get-GameText 'DepotHub.DepotZugBuilder')
        Say (Get-GameText 'DepotHub.AktiveWagenKampfenLagerwagenMusstDuErst')
        Show-DepotTrainSummary $Game.Player
        Show-OwnedWagons $Game.Player
        Show-InlineFields -Fields @(
            ((Get-GameText 'DepotHub.AktiveWagen01') -f @($Game.Player.Wagons).Count, (Get-TrainWagonLimit $Game.Player))
        )
        Say ''
        Show-MenuOption '1' (Get-GameText 'DepotHub.WagenAusDemBestandMontieren')
        Show-MenuOption '2' (Get-GameText 'DepotHub.MontiertenWagenInDenBestandAbstellen')
        Show-MenuOption '3' (Get-GameText 'DepotHub.WagenUmpositionierenReihenfolgeBestimmtTrefferziel')
        Show-MenuOption '4' (Get-GameText 'DepotHub.AbgestelltenWagenZumRucknahmepreisVerkaufen')
        Show-MenuOption 'H' (Get-GameText 'DepotHub.WasIstDerZugBuilder')
        Show-MenuOption '0' (Get-GameText 'DepotHub.ZuruckZumDepot')
        Say ''
        $choice = Read-Choice (Get-GameText 'DepotHub.Builder')
        $message = ''

        switch ($choice) {
            '1' {
                if (@($Game.Player.OwnedWagons).Count -eq 0) {
                    Say (Get-GameText 'DepotHub.DerWagenbestandIstLeerNeueWagenGibt')
                    Pause-Info
                    continue
                }
                $answer = Read-Choice (Get-GameText 'DepotHub.BestandsnummerZumMontieren')
                if ($answer -match '^\d+$' -and
                    (Equip-OwnedWagon $Game.Player ([int]$answer - 1))) {
                    $message = (Get-GameText 'DepotHub.WagenMontiert')
                }
                else { Say (Get-GameText 'DepotHub.UngultigeBestandsnummer'); Pause-Info }
            }
            '2' {
                $answer = Read-Choice (Get-GameText 'DepotHub.MontierteWagennummerZumAbstellen')
                if ($answer -match '^\d+$' -and
                    (Store-Wagon $Game.Player ([int]$answer - 1))) {
                    $message = (Get-GameText 'DepotHub.WagenInDenBestandGestellt')
                }
                else {
                    Say (Get-GameText 'DepotHub.UngultigeNummerOderLetzterPersonenwagenDesZuges')
                    Pause-Info
                }
            }
            '3' {
                $from = Read-Choice (Get-GameText 'DepotHub.BisherigeWagennummer')
                $to = Read-Choice (Get-GameText 'DepotHub.NeuePosition1Vorne')
                if ($from -match '^\d+$' -and $to -match '^\d+$' -and
                    (Move-Wagon $Game.Player ([int]$from - 1) ([int]$to - 1))) {
                    $message = (Get-GameText 'DepotHub.WagenreihenfolgeAktualisiert')
                }
                else { Say (Get-GameText 'DepotHub.UngultigePosition'); Pause-Info }
            }
            '4' {
                if (@($Game.Player.OwnedWagons).Count -eq 0) {
                    Say (Get-GameText 'DepotHub.KeineWagenImLager')
                    Pause-Info
                    continue
                }
                $answer = Read-Choice (Get-GameText 'DepotHub.BestandsnummerZumVerkaufen')
                if ($answer -match '^\d+$' -and [int]$answer -ge 1 -and
                    [int]$answer -le @($Game.Player.OwnedWagons).Count) {
                    $wagon = $Game.Player.OwnedWagons[[int]$answer - 1]
                    $definition = Get-WagonDefinition ([string]$wagon.Kind)
                    $resale = Complete-WagonResale $Game ([int]$answer - 1) `
                        ([int]$definition.Price) 65
                    $message = (Get-GameText 'DepotHub.WagenVerkauft') + $resale + (Get-GameText 'DepotHub.ChfEnde')
                }
                else { Say (Get-GameText 'DepotHub.UngultigeBestandsnummer'); Pause-Info }
            }
            'H' { Show-GameHelp 'Builder'; continue }
            '0' { return }
            default { Say (Get-GameText 'DepotHub.UngultigeEingabe'); Pause-Info }
        }

        if ($message) {
            Add-GameLog $Game $message
            Save-Game $Game
            Say $message
            Pause-Info
        }
    }
}

function Service-Loop($Game) {
    while ($true) {
        Clear-ScreenSafe
        Show-Section (Get-GameText 'DepotHub.DepotServiceGratis')
        Say (Get-GameText 'DepotHub.NachEinerNiederlageDenKomplettservice1Wahlen')
        Show-DepotTrainSummary $Game.Player
        Say ''
        Show-MenuOption '1' (Get-GameText 'DepotHub.KomplettserviceWagenPassagiereUndEnergie')
        Show-MenuOption '2' (Get-GameText 'DepotHub.WagenReparierenUndWiederAnhangen')
        Show-MenuOption '3' (Get-GameText 'DepotHub.PassagiereAufStandardbelegungAuffullen')
        Show-MenuOption '4' (Get-GameText 'DepotHub.EnergieAuffullen')
        Show-MenuOption '0' (Get-GameText 'DepotHub.ZuruckZumDepot')
        Say ''
        $choice = Read-Choice (Get-GameText 'DepotHub.Service')
        $message = ''
        switch ($choice) {
            '1' { $message = Repair-TrainAtDepot $Game }
            '2' { $message = Repair-WagonsAtDepot $Game }
            '3' { $message = Refill-PassengersAtDepot $Game }
            '4' { $message = Refill-EnergyAtDepot $Game }
            '0' { return }
            default { Say (Get-GameText 'DepotHub.UngultigeEingabe'); Pause-Info }
        }
        if ($message) {
            Say $message
            Add-GameLog $Game $message
            Save-Game $Game
            Pause-Info
        }
    }
}

# Kurze Einführung nur beim ersten Start. Überspringen ist möglich;
# Details bleiben immer über [H] abrufbar.
function Show-FirstJourneyGuide($Game) {
    Clear-ScreenSafe
    Show-Section (Get-GameText 'DepotHub.WillkommenBeiSbbJrpg')
    Say (Get-GameText 'DepotHub.DuSteuerstEinenZugGegenAndereZuge')
    Say (Get-GameText 'DepotHub.ZielGewinneDeineErsteFahrtDanachKannst')
    Say ''
    Show-MenuOption '1' (Get-GameText 'DepotHub.KurzeEinfuhrung3Schritte')
    Show-MenuOption '0' (Get-GameText 'DepotHub.DirektLosspielen')
    $answer = Read-Choice (Get-GameText 'DepotHub.Start')
    if ($answer -eq '1') {
        Clear-ScreenSafe
        Show-Section (Get-GameText 'DepotHub.Schritt13Depot')
        Say (Get-GameText 'DepotHub.DiesIstDeineBasisHierKannstDu')
        Say (Get-GameText 'DepotHub.FurDenErstenKampfBrauchstDuNoch')
        Pause-Info
        Clear-ScreenSafe
        Show-Section (Get-GameText 'DepotHub.Schritt23Kampf')
        Say (Get-GameText 'DepotHub.ImKampfSindAngriff1UndVerteidigung')
        Say (Get-GameText 'DepotHub.Essen4HeiltSofernVerfugbar')
        Say (Get-GameText 'DepotHub.WeitereAktionenFindestDuUnterA')
        Pause-Info
        Clear-ScreenSafe
        Show-Section (Get-GameText 'DepotHub.Schritt33Fortschritt')
        Say (Get-GameText 'DepotHub.SiegeBringenGeldUndXpShopwagenLanden')
        Say (Get-GameText 'DepotHub.ImZugBuilderMontierstDuGekaufteWagen')
        Say (Get-GameText 'DepotHub.0FuhrtZuruckHOffnetInVielen')
        Pause-Info
    }
    $Game.TutorialSeen = $true
    Save-Game $Game
}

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

# Selten benötigte Informationen müssen nicht das Hauptmenü überladen.
function Depot-InformationMenu($Game) {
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
                Pause-Info
            }
            '2' {
                Clear-ScreenSafe
                Show-Section (Get-GameText 'DepotHub.InventarUndPersonal')
                Say (Get-GameText 'DepotHub.WagenInDeinemZugOderImLager')
                Say (Get-GameText 'DepotHub.UpgradesDauerhafteEffekteKeineVerwendbarenGegenstande')
                Say (Get-GameText 'DepotHub.FahigkeitenKommenAutomatischVonMontierten12')
                Say ((Get-GameText 'DepotHub.Billetkontrolleur0EinEinsatzProAbschnitt') -f $Game.Player.Inspector)
                Say ((Get-GameText 'DepotHub.MarktNachschub0Marktberuhigung1') -f
                    $Game.Economy.CoolingSingle, $Game.Economy.CoolingAll)
                Say (Get-GameText 'DepotHub.LieferantenvertrageUnterShopLieferanten')
                Pause-Info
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
                Pause-Info
            }
            'S' { Save-Game $Game; return 'S' }
            '0' { return }
            default { Say (Get-GameText 'DepotHub.BitteEineAngezeigteTasteEingeben'); Pause-Info }
        }
    }
}
