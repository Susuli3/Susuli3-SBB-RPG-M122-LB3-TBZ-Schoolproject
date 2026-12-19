#requires -Version 7.6
# Lieferantenverträge anzeigen und auswählen.

function Show-ShopContractMenu($Game) {
    while ($true) {
        Clear-ScreenSafe
        Show-Section (Get-GameText 'DepotMenue.Lieferantenauftrage')
        Show-QuickTrainSummary $Game.Player
        Show-InlineFields -Fields @(((Get-GameText 'DepotMenue.Reputation0100') -f $Game.Reputation))
        if ($null -ne $Game.Economy.ActiveContract) {
            $active = $Game.Economy.ActiveContract
            Write-GameMessage ((Get-GameText 'DepotMenue.LaufenderAuftrag0Fortschritt1') -f $active.Id, $active.Progress)
        }
        if ($null -ne $Game.Economy.ActiveBenefit) {
            $benefit = $Game.Economy.ActiveBenefit
            Write-GameMessage ((Get-GameText 'DepotMenue.AktiverVorteil01KaufeVerbleibend') -f $benefit.Id, $benefit.RemainingPurchases)
        }
        Write-GameMessage ''
        $contractCatalog = @(Get-ContractCatalog)
        for ($contractIndex = 0; $contractIndex -lt $contractCatalog.Count; $contractIndex++) {
            $contractDefinition = $contractCatalog[$contractIndex]
            Show-MenuOption ([string]($contractIndex+1)) ($contractDefinition.Name + (Get-GameText 'DepotMenue.Ruf') + $contractDefinition.MinimumReputation + ')')
            Write-GameMessage ('        ' + $contractDefinition.Description)
        }
        Show-MenuOption 'H' (Get-GameText 'Hauptmenue.Spielhandbuch')
        Show-MenuOption '0' (Get-GameText 'DepotMenue.ZuruckZumShop')
        $choice = Read-Choice (Get-GameText 'DepotMenue.Auftrag')
        if ($choice -eq '0') { return }
        if ($choice -eq 'H') { Show-GameHelp 'Vertraege'; continue }
        $index = ConvertTo-SelectionIndex -Text $choice -Count $contractCatalog.Count
        if ($index -lt 0 -or $index -ge $contractCatalog.Count) {
            Write-GameMessage (Get-GameText 'DepotMenue.UngultigeAuswahl')
        }
        elseif (Start-SupplierContract $Game $contractCatalog[$index].Id) {
            Write-GameMessage ((Get-GameText 'DepotMenue.AuftragAngenommen') + $contractCatalog[$index].Name)
            Save-Game $Game
        }
        else { Write-GameMessage (Get-GameText 'DepotMenue.NochNichtVerfugbarOderBereitsVertragVorteil') }
        Wait-GameConfirmation
    }
}

