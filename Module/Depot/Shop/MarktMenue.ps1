#requires -Version 7.6
# Marktansicht und Nachschublieferungen.

function Show-ShopMarketMenu($Game) {
    while ($true) {
        Clear-ScreenSafe
        Show-Section (Get-GameText 'DepotMenue.MarktNachfrageUndLieferungen')
        Show-QuickTrainSummary $Game.Player
        Show-InlineFields -Fields @(
            ((Get-GameText 'DepotMenue.Nachschublieferungen0') -f $Game.Economy.CoolingSingle)
            ((Get-GameText 'DepotMenue.Marktberuhigungen0') -f $Game.Economy.CoolingAll)
        )
        Write-GameMessage (Get-GameText 'DepotMenue.LieferantenFullenWarenbestandeNachJedemZweitenKampf')
        Write-GameMessage (Get-GameText 'DepotMenue.NachschubReduziertDenNachfrageaufschlagNichtDenBasispreis')
        Write-GameMessage ''
        Show-Subsection (Get-GameText 'DepotMenue.AktuelleWarennachfrage')
        $productIdentifiers = @('Second','First','Restaurant','Doppelstock','Compliance','BahnhofJoker','Traktion')
        $marketOptions = [ordered]@{}
        for ($productIndex=0; $productIndex -lt $productIdentifiers.Count; $productIndex++) {
            $productIdentifier = $productIdentifiers[$productIndex]
            $marketOptions[[string]($productIndex + 1)] = ((Get-GameText 'DepotMenue.012Nachfragepunkte') -f ($productIndex+1), (Get-GameText ('Produkte.' + $productIdentifier)), $Game.Economy.Demand.$productIdentifier) -replace '^\s*\d+\s*[.)]?\s*', ''
        }
        Write-GameMessage ''
        $marketOptions['A'] = Get-GameText 'DepotMenue.MarktberuhigungAlleProdukte1Nachfrage'
        $marketOptions['H'] = Get-GameText 'Hauptmenue.Spielhandbuch'
        $marketOptions['0'] = Get-GameText 'DepotMenue.ZuruckZumShop'
        Show-MenuGrid $marketOptions
        $choice = Read-Choice (Get-GameText 'DepotMenue.Markt')
        if ($choice -eq '0') { return }
        if ($choice -eq 'H') { Show-GameHelp 'Markt'; continue }
        $success = $false
        if ($choice -eq 'A') { $success = Use-MarketCooling $Game 'Alle' }
        else {
            $productIndex = ConvertTo-SelectionIndex -Text $choice -Count $productIdentifiers.Count
            if ($productIndex -ge 0) { $success = Use-MarketCooling $Game 'Einzel' $productIdentifiers[$productIndex] }
        }
        if ($success) {
            Write-GameMessage (Get-GameText 'DepotMenue.MarktberuhigungErfolgreichEingesetzt')
            Save-Game $Game
        }
        else { Write-GameMessage (Get-GameText 'DepotMenue.KeinePassendeLieferungOderNachfrageVorhanden') }
        Wait-GameConfirmation
    }
}
