#requires -Version 5.1
<#
DEPOT / SHOP (CLI)
Zeigt Wagen, Upgrades, Evolutionen und Items und verarbeitet Einkäufe.
Die Preise sind derzeit feste Demo-Werte. Sie hängen nicht vom Zufall ab.
Die tatsächlichen Zug-Evolutionen sind S -> IR (CHF 90) -> IC (CHF 140).
#>

# Buy-Item: Kontrolliert das Guthaben und zieht einen Preis nur bei ausreichendem Geld ab.
function Buy-Item($Game, [int]$Cost) {
    if ($Game.Player.Money -lt $Cost) { Say ('Zu teuer. Benötigt: CHF ' + $Cost); return $false }
    $Game.Player.Money -= $Cost
    return $true
}

# Repair-TrainAtDepot: Kostenloser Depot-Service für manuelle Genesung.
# Stellt Fahrgäste, HP und Energie wieder her, ohne Upgrades oder Geld zu ändern.
# Wird sowohl vom Depot-Menü [8] als auch von den Selbsttests verwendet.
function Repair-TrainAtDepot($Game) {
    Restore-Wagons $Game.Player
    foreach ($w in @($Game.Player.Wagons)) {
        # Der Service setzt die Standardbelegung auf 85% der Sitzplätze.
        $w.Passengers = [int][Math]::Floor($w.Capacity * 0.85)
        $w.InvalidTickets = [int][Math]::Floor($w.Passengers * 0.10)
    }
    $Game.Player.HP = (Get-Stats $Game.Player).MaxHP
    $Game.Player.Energy = $Game.Player.MaxEnergy
    $meldung = 'Zug instandgesetzt und Passagiere neu aufgenommen.'
    Add-GameLog $Game $meldung
    return $meldung
}

# Depot-Loop: Shop-Menü, Gratis-Service, Upgrades und Autosave.
function Depot-Loop($Game) {
    while ($true) {
        $evo = Get-NextTrainEvolution $Game.Player
        $stationStatus = if ($Game.StationUnlocked) { 'Freigeschaltet' } else { 'Gesperrt' }
        Clear-ScreenSafe
        Show-Section 'DEPOT / SHOP'
        if ($Game.ReturnToDepot) {
            Say '    Nach der Niederlage angekommen: [8] Service stellt den Zug wieder her.'
        }
        Show-DepotTrainSummary $Game.Player
        Say ('    Bahnhof-Joker: ' + $stationStatus + '   |   Billet-Compliance-Stufe: ' + $Game.Player.InspectorUpgrade)
        Show-RecentLog $Game

        Show-Subsection 'WAGEN KAUFEN'
        Say '    [1] 2. Klasse     CHF 45   Robuster Standardwagen: viele Passagiere, viel HP, wenig Schaden.'
        Say '    [2] 1. Klasse     CHF 55   Komfortwagen: weniger Plätze, dafür hoher Schaden pro Passagier.'
        Say '    [3] Restaurant    CHF 75   Supportwagen: produziert 1 Essen pro Runde im Kampf.'

        Show-Subsection 'UPGRADES / EVOS'
        Say '    [4] Doppelstock   CHF 65   1./2.-Klasse-Wagen auf 2 Stockwerke aufwerten; mehr Kapazität.'
        Say '    [5] Compliance    CHF 35   Weniger ungültige Tickets; Kontrollen werden sicherer.'
        Say ('    [6] Bahnhof-Joker ' + $(if ($Game.StationUnlocked) { '--- bereits frei' } else { 'CHF 50   Erlaubt Stationsaktionen in Bahnhof-Stages.' }))
        if ($evo.Available) {
            Say ('    [7] Zug-Evolution CHF ' + $evo.Cost + '   ' + $evo.Label + '   - ' + $evo.Description)
        } else {
            Say '    [7] Zug-Evolution ---      Maximalstufe bereits erreicht.'
        }

        Show-Subsection 'VERSORGUNG / PERSONEN'
        Say '    [8] Service gratis         Stellt HP, Energie, Wagons und Standard-Passagiere wieder her.'
        Say '    [9] Schülergruppe CHF 12   Einsetzbares Personen-Item für 2.-Klasse-Wagen.'
        Say '    [A] VIP-Gruppe     CHF 15   Einsetzbares Personen-Item für 1.-Klasse-Wagen.'

        Say ''
        Show-MenuOption 'D' 'Wagendetails anzeigen'
        Show-MenuOption '0' 'Zurück zum Hauptmenü'
        Say ''
        $choice = Read-Choice '  Depot'
        switch ($choice) {
            '1' { if (Buy-Item $Game 45) { Attach-Wagon $Game.Player (New-Wagon 'Second'); $msg = '2.-Klasse-Wagen gekauft.'; Say $msg; Add-GameLog $Game $msg } }
            '2' { if (Buy-Item $Game 55) { Attach-Wagon $Game.Player (New-Wagon 'First'); $msg = '1.-Klasse-Wagen gekauft.'; Say $msg; Add-GameLog $Game $msg } }
            '3' { if (Buy-Item $Game 75) { Attach-Wagon $Game.Player (New-Wagon 'Restaurant'); $msg = 'Restaurantwagen gekauft.'; Say $msg; Add-GameLog $Game $msg } }
            '4' {
                Show-Train $Game.Player
                $pick = Read-Choice 'Wagenindex (nur 1./2. Klasse, ein Stock)'
                if ($pick -match '^\d+$') {
                    $index = [int]$pick - 1
                    if ($index -ge 0 -and $index -lt @($Game.Player.Wagons).Count) {
                        $w = $Game.Player.Wagons[$index]
                        if ($w.Kind -ne 'Restaurant' -and $w.Decks -eq 1) {
                            if (Buy-Item $Game 65) { $w.Decks = 2; $w.Capacity *= 2; $msg = 'Evolution! Doppelstock mit mehr Kapazität.'; Say $msg; Add-GameLog $Game $msg }
                        } else { Say 'Wagen kann nicht evolvieren.'; Pause-Info }
                    }
                }
            }
            '5' {
                if ($Game.Player.InspectorUpgrade -lt 3) {
                    if (Buy-Item $Game 35) { $Game.Player.InspectorUpgrade++; foreach ($w in @($Game.Player.Wagons)) { $w.InvalidTickets = [int][Math]::Floor($w.InvalidTickets * 0.75) }; $msg = 'Ticket-Compliance verbessert: weniger Schwarzfahrer und Strafrisiko.'; Say $msg; Add-GameLog $Game $msg }
                }
                else { Say 'Upgrade schon maximal.'; Pause-Info }
            }
            '6' {
                if ($Game.StationUnlocked) { Say 'Schon freigeschaltet.'; Pause-Info }
                elseif (Buy-Item $Game 50) { $Game.StationUnlocked = $true; $msg = 'Bahnhof-Joker freigeschaltet!'; Say $msg; Add-GameLog $Game $msg }
            }
            '7' {
                if ($Game.Player.Category -eq 'S') {
                    if (Buy-Item $Game 90) { $Game.Player.Category = 'IR'; $Game.Player.Name = 'InterRegio Helvetia'; $msg = 'Zug evolviert zu InterRegio!'; Say $msg; Add-GameLog $Game $msg }
                }
                elseif ($Game.Player.Category -eq 'IR') {
                    if (Buy-Item $Game 140) { $Game.Player.Category = 'IC'; $Game.Player.Name = 'InterCity Helvetia'; $msg = 'Zug evolviert zu InterCity!'; Say $msg; Add-GameLog $Game $msg }
                }
                else { Say 'Höchste Klasse erreicht.'; Pause-Info }
            }
            '8' {
                $msg = Repair-TrainAtDepot $Game
                Say $msg
            }
            '9' { if (Buy-Item $Game 12) { $Game.Player.SchoolGroups++; $msg = 'Schülergruppe ins Inventar gelegt.'; Say $msg; Add-GameLog $Game $msg } }
            'A' { if (Buy-Item $Game 15) { $Game.Player.VIPGroups++; $msg = 'VIP-Gruppe ins Inventar gelegt.'; Say $msg; Add-GameLog $Game $msg } }
            'D' {
                Clear-ScreenSafe
                Show-Section 'WAGENDETAILS'
                $i = 1
                foreach ($w in @($Game.Player.Wagons)) {
                    Say ('    [' + $i + '] ' + (Wagon-Label $w))
                    Say ('        Status: ' + $(if ($w.Derailed) { 'ENTGLEIST' } else { 'aktiv' }) + '   Passagiere: ' + $w.Passengers + '/' + $w.Capacity)
                    Say ('        Effekt: ' + (Wagon-EffectText $w))
                    Say ''
                    $i++
                }
                Pause-Info
            }
            '0' { Save-Game $Game; return }
            default { Say 'Ungültige Eingabe.'; Pause-Info }
        }
        # Autosave nach der Menüauswahl; auch bei mehreren Einkäufen.
        Save-Game $Game
    }
}
