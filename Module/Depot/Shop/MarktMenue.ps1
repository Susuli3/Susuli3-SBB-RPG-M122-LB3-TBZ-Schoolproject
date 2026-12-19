#requires -Version 7.6
# Marktansicht und Nachschublieferungen.

function Shop-MarketMenu($Game) {
    while ($true) {
        Clear-ScreenSafe
        Show-Section (Get-GameText 'DepotMenue.MarktNachfrageUndLieferungen')
        Show-InlineFields -Fields @(
            ((Get-GameText 'DepotMenue.Nachschublieferungen0') -f $Game.Economy.CoolingSingle)
            ((Get-GameText 'DepotMenue.Marktberuhigungen0') -f $Game.Economy.CoolingAll)
        )
        Say (Get-GameText 'DepotMenue.LieferantenFullenWarenbestandeNachJedemZweitenKampf')
        Say (Get-GameText 'DepotMenue.NachschubReduziertDenNachfrageaufschlagNichtDenBasispreis')
        Say ''
        Show-Subsection (Get-GameText 'DepotMenue.AktuelleWarennachfrage')
        $productIdentifiers = @('Second','First','Restaurant','Doppelstock','Compliance','BahnhofJoker','Traktion','Energie')
        for ($productIndex=0; $productIndex -lt $productIdentifiers.Count; $productIndex++) {
            $productIdentifier = $productIdentifiers[$productIndex]
            Say ((Get-GameText 'DepotMenue.012Nachfragepunkte') -f ($productIndex+1), (Get-GameText ('Produkte.' + $productIdentifier)), $Game.Economy.Demand.$productIdentifier)
        }
        Say ''
        Show-MenuOption 'A' (Get-GameText 'DepotMenue.MarktberuhigungAlleProdukte1Nachfrage')
        Show-MenuOption 'H' (Get-GameText 'Hauptmenue.Spielhandbuch')
        Show-MenuOption '0' (Get-GameText 'DepotMenue.ZuruckZumShop')
        $choice = Read-Choice (Get-GameText 'DepotMenue.Markt')
        if ($choice -eq '0') { return }
        if ($choice -eq 'H') { Show-GameHelp 'Markt'; continue }
        $success = $false
        if ($choice -eq 'A') { $success = Use-MarketCooling $Game 'Alle' }
        elseif ($choice -match '^[1-8]$') { $success = Use-MarketCooling $Game 'Einzel' $productIdentifiers[[int]$choice - 1] }
        if ($success) {
            Say (Get-GameText 'DepotMenue.MarktberuhigungErfolgreichEingesetzt')
            Save-Game $Game
        }
        else { Say (Get-GameText 'DepotMenue.KeinePassendeLieferungOderNachfrageVorhanden') }
        Pause-Info
    }
}
