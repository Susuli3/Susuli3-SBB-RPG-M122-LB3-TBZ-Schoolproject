#requires -Version 7.6
# Verwaltet montierte und gelagerte Wagen.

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
                $sourceWagonNumber = Read-Choice (Get-GameText 'DepotHub.BisherigeWagennummer')
                $destinationWagonNumber = Read-Choice (Get-GameText 'DepotHub.NeuePosition1Vorne')
                if ($sourceWagonNumber -match '^\d+$' -and $destinationWagonNumber -match '^\d+$' -and
                    (Move-Wagon $Game.Player ([int]$sourceWagonNumber - 1) ([int]$destinationWagonNumber - 1))) {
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
