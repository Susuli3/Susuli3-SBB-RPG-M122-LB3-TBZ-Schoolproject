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

# Bestand und Formation werden getrennt behandelt. Die Auswahl selbst verändert keine Wagen; erst die bestätigte Operation darf speichern.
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
                $answer = Read-WagonSelection -Wagons @($Game.Player.OwnedWagons) -Prompt 'Wagen zum Montieren wählen'
                if ($answer -eq '0') { continue }
                $wagonIndex = ConvertTo-SelectionIndex -Text $answer -Count @($Game.Player.OwnedWagons).Count
                if ($wagonIndex -ge 0 -and (Equip-OwnedWagon $Game.Player $wagonIndex)) {
                    $message = (Get-GameText 'DepotHub.WagenMontiert')
                }
                else { Write-GameMessage (Get-GameText 'DepotHub.UngultigeBestandsnummer'); Wait-GameConfirmation }
            }
            '2' {
                $answer = Read-WagonSelection -Wagons @($Game.Player.Wagons) -Prompt 'Wagen zum Abstellen wählen'
                if ($answer -eq '0') { continue }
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
                $sourceWagonNumber = Read-WagonSelection -Wagons @($Game.Player.Wagons) -Prompt 'Wagen zum Verschieben wählen' -Formation $Game.Player
                if ($sourceWagonNumber -eq '0') { continue }
                $sourceWagonIndex = ConvertTo-SelectionIndex -Text $sourceWagonNumber -Count @($Game.Player.Wagons).Count
                if ($sourceWagonIndex -lt 0) {
                    Write-GameMessage (Get-GameText 'DepotHub.UngultigePosition')
                    Wait-GameConfirmation
                    continue
                }
                $destinationWagonNumber = Read-WagonSelection -Wagons @($Game.Player.Wagons) -Prompt 'Neue Position wählen (1 = vorne)' -Formation $Game.Player -MovingWagonIndex $sourceWagonIndex
                if ($destinationWagonNumber -eq '0') { continue }
                $destinationWagonIndex = ConvertTo-SelectionIndex -Text $destinationWagonNumber -Count @($Game.Player.Wagons).Count
                if ($destinationWagonIndex -ge 0 -and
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
                $answer = Read-WagonSelection -Wagons @($Game.Player.OwnedWagons) -Prompt 'Wagen zum Verkaufen wählen'
                if ($answer -eq '0') { continue }
                $wagonIndex = ConvertTo-SelectionIndex -Text $answer -Count @($Game.Player.OwnedWagons).Count
                if ($wagonIndex -ge 0) {
                    $wagon = $Game.Player.OwnedWagons[$wagonIndex]
                    if ($wagon.StarterWagon -and $Game.Wins -eq 0) {
                        Write-GameMessage 'Startwagen erst nach dem ersten Sieg verkaufen.'
                        Wait-GameConfirmation
                        continue
                    }
                    $definition = Get-WagonDefinition ([string]$wagon.Kind)
                    if (-not (Read-SafeConfirmation 'Diesen Wagen wirklich verkaufen?')) { continue }
                    $resale = Complete-WagonResale $Game $wagonIndex `
                        ([int]$definition.Price) ([int]$script:DepotUpgrades.Doppelstock.Price)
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
