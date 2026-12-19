#requires -Version 7.6
# Einstieg in die Shop-Kategorien.

# Einstieg: Maximal vier Kategorien statt elf Kaufaktionen auf einer Seite.
function Shop-Loop($Game) {
    while ($true) {
        Clear-ScreenSafe
        Show-Section (Get-GameText 'DepotMenue.ShopWasBrauchstDu')
        Show-QuickTrainSummary $Game.Player
        Say ''
        $categoryOptions = [ordered]@{}
        foreach ($categoryKey in ($script:ShopDefinition.Kategorien.Keys | Sort-Object)) {
            $categoryOptions[$categoryKey] = Get-GameText $script:ShopDefinition.Kategorien[$categoryKey]
        }
        $categoryOptions['H'] = Get-GameText 'DepotMenue.SpielhandbuchShop'
        $categoryOptions['0'] = Get-GameText 'DepotMenue.ZuruckZumDepot'
        Show-MenuGrid $categoryOptions
        $choice = Read-Choice (Get-GameText 'DepotMenue.Shopkategorie')
        switch ($choice) {
            '1' { Shop-CategoryLoop $Game 'Wagen' }
            '2' { Shop-CategoryLoop $Game 'Upgrades' }
            '3' { Shop-MarketMenu $Game }
            '4' { Shop-ContractMenu $Game }
            'H' { Show-GameHelp 'Shop' }
            '0' { return }
            default { Say (Get-GameText 'DepotMenue.BitteEineAngezeigteTasteEingeben'); Pause-Info }
        }
    }
}
