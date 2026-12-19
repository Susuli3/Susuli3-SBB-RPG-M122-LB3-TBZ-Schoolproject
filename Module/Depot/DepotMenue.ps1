#requires -Version 5.1
<#
DepotMenü.ps1 - Depot-Menü
Zeigt Shop, Evolutionen und Versorgung an und verarbeitet die Auswahl.

Diese Implementierungsdatei wird von Depot.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Depot-Loop: Hauptschleife des Shops.
# Jeder Kauf prüft das Guthaben über Buy-Item. Im Anschluss an die Auswahl
# wird gespeichert. Der kostenlose Service wird bewusst manuell ausgefuehrt.
function Depot-Loop($Game) {
    while ($true) {
        $nextEvolution = Get-NextTrainEvolution $Game.Player
        $stationStatus = if ($Game.StationUnlocked) {
            'Freigeschaltet'
        } else {
            'Gesperrt'
        }
        Clear-ScreenSafe
        Show-Section 'DEPOT / SHOP'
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
        Say ('   [6] Bahnhof-Joker ' + $(if ($Game.StationUnlocked) {
            '--- bereits frei'
        } else {
            'CHF 50   Erlaubt Stationsaktionen in Bahnhof-Stages.'
        }))
        if ($nextEvolution.Available) {
            Say ('   [7] Zug-Evolution CHF ' + $nextEvolution.Cost + '   ' + $nextEvolution.Label + '   - ' + $nextEvolution.Description)
        } else {
            Say '    [7] Zug-Evolution ---      Maximalstufe bereits erreicht.'
        }

        Show-Subsection 'VERSORGUNG / PERSONEN'
        Say '    [8] Service gratis         Stellt HP, Energie, Wagons und Standard-Passagiere wieder her.'
        Say '    [9] Schülergruppe CHF 12   Einsetzbares Personen-Item für 2.-Klasse-Wagen.'
        Say '    [A] VIP-Gruppe    CHF 15   Einsetzbares Personen-Item für 1.-Klasse-Wagen.'

        Say ''
        Show-MenuOption 'D' 'Wagendetails anzeigen'
        Show-MenuOption '0' 'Zurück zum Hauptmenü'
        Say ''
        $choice = Read-Choice '  Depot'
        switch ($choice) {
            '1' {
                if (Buy-Item $Game 45) {
                    Attach-Wagon $Game.Player (New-Wagon 'Second')
                    $message = '2.-Klasse-Wagen gekauft.'
                    Say $message
                    Add-GameLog $Game $message
                }
            }
            '2' {
                if (Buy-Item $Game 55) {
                    Attach-Wagon $Game.Player (New-Wagon 'First')
                    $message = '1.-Klasse-Wagen gekauft.'
                    Say $message
                    Add-GameLog $Game $message
                }
            }
            '3' {
                if (Buy-Item $Game 75) {
                    Attach-Wagon $Game.Player (New-Wagon 'Restaurant')
                    $message = 'Restaurantwagen gekauft.'
                    Say $message
                    Add-GameLog $Game $message
                }
            }
            '4' {
                Show-Train $Game.Player
                $pick = Read-Choice 'Wagenindex (nur 1./2. Klasse, ein Stock)'
                if ($pick -match '^\d+$') {
                    $index = [int]$pick - 1
                    if ($index -ge 0 -and $index -lt @($Game.Player.Wagons).Count) {
                        $wagon = $Game.Player.Wagons[$index]
                        if ($wagon.Kind -ne 'Restaurant' -and $wagon.Decks -eq 1) {
                            if (Buy-Item $Game 65) {
                                $wagon.Decks = 2
                                $wagon.Capacity *= 2
                                $message = 'Evolution! Doppelstock mit mehr Kapazität.'
                                Say $message
                                Add-GameLog $Game $message
                            }
                        } else {
                            Say 'Wagen kann nicht evolvieren.'
                            Pause-Info
                        }
                    }
                }
            }
            '5' {
                if ($Game.Player.InspectorUpgrade -lt 3) {
                    if (Buy-Item $Game 35) {
                        $Game.Player.InspectorUpgrade++
                        foreach ($wagon in @($Game.Player.Wagons)) {
                            $wagon.InvalidTickets = [int][Math]::Floor($wagon.InvalidTickets * 0.75)
                        }
                        $message = 'Ticket-Compliance verbessert: weniger Schwarzfahrer und Strafrisiko.'
                        Say $message
                        Add-GameLog $Game $message
                    }
                }
                else {
                    Say 'Upgrade schon maximal.'
                    Pause-Info
                }
            }
            '6' {
                if ($Game.StationUnlocked) {
                    Say 'Schon freigeschaltet.'
                    Pause-Info
                }
                elseif (Buy-Item $Game 50) {
                    $Game.StationUnlocked = $true
                    $message = 'Bahnhof-Joker freigeschaltet!'
                    Say $message
                    Add-GameLog $Game $message
                }
            }
            '7' {
                if ($Game.Player.Category -eq 'S') {
                    if (Buy-Item $Game 90) {
                        $Game.Player.Category = 'IR'
                        $Game.Player.Name = 'InterRegio Helvetia'
                        $message = 'Zug evolviert zu InterRegio!'
                        Say $message
                        Add-GameLog $Game $message
                    }
                }
                elseif ($Game.Player.Category -eq 'IR') {
                    if (Buy-Item $Game 140) {
                        $Game.Player.Category = 'IC'
                        $Game.Player.Name = 'InterCity Helvetia'
                        $message = 'Zug evolviert zu InterCity!'
                        Say $message
                        Add-GameLog $Game $message
                    }
                }
                else {
                    Say 'Höchste Klasse erreicht.'
                    Pause-Info
                }
            }
            '8' {
                # Der Service selbst steht im Shop-Untermodul: keine Doppelimplementierung.
                $message = Repair-TrainAtDepot $Game
                Say $message
                Add-GameLog $Game $message
            }
            '9' {
                if (Buy-Item $Game 12) {
                    $Game.Player.SchoolGroups++
                    $message = 'Schülergruppe ins Inventar gelegt.'
                    Say $message
                    Add-GameLog $Game $message
                }
            }
            'A' {
                if (Buy-Item $Game 15) {
                    $Game.Player.VIPGroups++
                    $message = 'VIP-Gruppe ins Inventar gelegt.'
                    Say $message
                    Add-GameLog $Game $message
                }
            }
            'D' {
                Clear-ScreenSafe
                Show-Section 'WAGENDETAILS'
                $i = 1
                foreach ($wagon in @($Game.Player.Wagons)) {
                    Say ('    [' + $i + '] ' + (Wagon-Label $wagon))
                    Say ('        Status: ' + $(if ($wagon.Derailed) {
                        'ENTGLEIST'
                    } else {
                        'aktiv'
                    }) + '   Passagiere: ' + $wagon.Passengers + '/' + $wagon.Capacity)
                    Say ('        Effekt: ' + (Wagon-EffectText $wagon))
                    Say ''
                    $i++
                }
                Pause-Info
            }
            '0' {
                Save-Game $Game
                return
            }
            default {
                Say 'Ungültige Eingabe.'
                Pause-Info
            }
        }
        # Autosave nach der Menüauswahl; auch bei mehreren Einkäufen.
        Save-Game $Game
    }
}
