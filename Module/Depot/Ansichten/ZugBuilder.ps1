#requires -Version 7.6
# Verwaltet montierte und gelagerte Wagen.

function Show-OwnedWagons($Train) {
    Show-Subsection (Get-GameText 'DepotHub.WagenbestandNichtMontiert')
    if (@($Train.OwnedWagons).Count -eq 0) {
        Write-GameMessage (Get-GameText 'DepotHub.NochKeineAbmontiertenOderNeuGekauftenWagen')
        return
    }
    Show-WagonInventory @($Train.OwnedWagons)
}

function Start-BuilderLoop($Game) {
    while ($true) {
        Clear-ScreenSafe
        Show-Section (Get-GameText 'DepotHub.DepotZugBuilder')
        Write-GameMessage (Get-GameText 'DepotHub.AktiveWagenKampfenLagerwagenMusstDuErst')
        Show-DepotTrainSummary $Game.Player
        Show-OwnedWagons $Game.Player
        Show-InlineFields -Fields @(
            ((Get-GameText 'DepotHub.AktiveWagen01') -f @($Game.Player.Wagons).Count, (Get-TrainWagonLimit $Game.Player))
        )
        Write-GameMessage ''
        Show-MenuGrid ([ordered]@{
            '1' = (Get-GameText 'DepotHub.WagenAusDemBestandMontieren')
            '2' = (Get-GameText 'DepotHub.MontiertenWagenInDenBestandAbstellen')
            '3' = (Get-GameText 'DepotHub.WagenUmpositionierenReihenfolgeBestimmtTrefferziel')
            '4' = (Get-GameText 'DepotHub.AbgestelltenWagenZumRucknahmepreisVerkaufen')
            'H' = (Get-GameText 'DepotHub.WasIstDerZugBuilder')
            '0' = (Get-GameText 'DepotHub.ZuruckZumDepot')
        })
        Write-GameMessage ''
        $choice = Read-Choice (Get-GameText 'DepotHub.Builder')
        $message = ''

        switch ($choice) {
            '1' {
                if (@($Game.Player.OwnedWagons).Count -eq 0) {
                    Write-GameMessage (Get-GameText 'DepotHub.DerWagenbestandIstLeerNeueWagenGibt')
                    Wait-GameConfirmation
                    continue
                }
                $answer = Read-Choice (Get-GameText 'DepotHub.BestandsnummerZumMontieren')
                $wagonIndex = ConvertTo-SelectionIndex -Text $answer -Count @($Game.Player.OwnedWagons).Count
                if ($wagonIndex -ge 0 -and (Equip-OwnedWagon $Game.Player $wagonIndex)) {
                    $message = (Get-GameText 'DepotHub.WagenMontiert')
                }
                else { Write-GameMessage (Get-GameText 'DepotHub.UngultigeBestandsnummer'); Wait-GameConfirmation }
            }
            '2' {
                $answer = Read-Choice (Get-GameText 'DepotHub.MontierteWagennummerZumAbstellen')
                $wagonIndex = ConvertTo-SelectionIndex -Text $answer -Count @($Game.Player.Wagons).Count
                if ($wagonIndex -ge 0 -and (Store-Wagon $Game.Player $wagonIndex)) {
                    $message = (Get-GameText 'DepotHub.WagenInDenBestandGestellt')
                }
                else {
                    Write-GameMessage (Get-GameText 'DepotHub.UngultigeNummerOderLetzterPersonenwagenDesZuges')
                    Wait-GameConfirmation
                }
            }
            '3' {
                $sourceWagonNumber = Read-Choice (Get-GameText 'DepotHub.BisherigeWagennummer')
                $destinationWagonNumber = Read-Choice (Get-GameText 'DepotHub.NeuePosition1Vorne')
                $sourceWagonIndex = ConvertTo-SelectionIndex -Text $sourceWagonNumber -Count @($Game.Player.Wagons).Count
                $destinationWagonIndex = ConvertTo-SelectionIndex -Text $destinationWagonNumber -Count @($Game.Player.Wagons).Count
                if ($sourceWagonIndex -ge 0 -and $destinationWagonIndex -ge 0 -and
                    (Move-Wagon $Game.Player $sourceWagonIndex $destinationWagonIndex)) {
                    $message = (Get-GameText 'DepotHub.WagenreihenfolgeAktualisiert')
                }
                else { Write-GameMessage (Get-GameText 'DepotHub.UngultigePosition'); Wait-GameConfirmation }
            }
            '4' {
                if (@($Game.Player.OwnedWagons).Count -eq 0) {
                    Write-GameMessage (Get-GameText 'DepotHub.KeineWagenImLager')
                    Wait-GameConfirmation
                    continue
                }
                $answer = Read-Choice (Get-GameText 'DepotHub.BestandsnummerZumVerkaufen')
                $wagonIndex = ConvertTo-SelectionIndex -Text $answer -Count @($Game.Player.OwnedWagons).Count
                if ($wagonIndex -ge 0) {
                    $wagon = $Game.Player.OwnedWagons[$wagonIndex]
                    $definition = Get-WagonDefinition ([string]$wagon.Kind)
                    $resale = Complete-WagonResale $Game $wagonIndex `
                        ([int]$definition.Price) 65
                    $message = (Get-GameText 'DepotHub.WagenVerkauft') + $resale + (Get-GameText 'DepotHub.ChfEnde')
                }
                else { Write-GameMessage (Get-GameText 'DepotHub.UngultigeBestandsnummer'); Wait-GameConfirmation }
            }
            'H' { Show-GameHelp 'Builder'; continue }
            '0' { return }
            default { Write-GameMessage (Get-GameText 'DepotHub.UngultigeEingabe'); Wait-GameConfirmation }
        }

        if ($message) {
            Add-GameLog $Game $message
            Save-Game $Game
            Write-GameMessage $message
            Wait-GameConfirmation
        }
    }
}
