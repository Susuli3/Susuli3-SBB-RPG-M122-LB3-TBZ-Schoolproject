#requires -Version 5.1
<#
DepotMenü.ps1 - Depot-Menü
Zeigt Shop, Evolutionen und Versorgung an und verarbeitet die Auswahl.

Diese Implementierungsdatei wird von Depot.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Show-DepotOption: Einheitliche Spalten fuer Taste, Artikel, Preis und Wirkung.
# Die Einrueckung wird nur einmal hier festgelegt. Anders als feste Leerzeichen
# bleibt die Ausrichtung korrekt, wenn eine Preiszahl laenger wird.
# Diese Hilfsfunktion bleibt privat im Depot-Modul.
function Show-DepotOption([string]$Key, [string]$Name, [string]$PriceText, [string]$Description) {
    Say ('    [{0}] {1,-15} {2,-10} {3}' -f $Key, $Name, $PriceText, $Description)
}


# Depot-Loop: Hauptschleife des Shops.
# Jeder Kauf prüft das Guthaben über Buy-Item. Im Anschluss an die Auswahl
# wird gespeichert. Der kostenlose Service wird bewusst manuell ausgefuehrt.
function Depot-Loop($Game) {
    while ($true) {
        $nextEvolution = Get-NextTrainEvolution $Game.Player

        # Einmal pro Menueaufbau aus den Datentabellen lesen.
        $secondClassPrice = [int]((Get-WagonDefinition 'Second').Price)
        $firstClassPrice = [int]((Get-WagonDefinition 'First').Price)
        $restaurantPrice = [int]((Get-WagonDefinition 'Restaurant').Price)
        $doubleDeckPrice = [int]$script:DepotUpgrades.Doppelstock.Price
        $compliancePrice = [int]$script:DepotUpgrades.Compliance.Price
        $stationJokerPrice = [int]$script:DepotUpgrades.BahnhofJoker.Price
        $schoolGroupPrice = [int]((Get-PassengerItemDefinition 'S').Price)
        $vipGroupPrice = [int]((Get-PassengerItemDefinition 'V').Price)

        $stationStatus = if ($Game.StationUnlocked) {
            'Freigeschaltet'
        }
        else {
            'Gesperrt'
        }

        Clear-ScreenSafe
        Show-Section 'DEPOT / SHOP'
        Show-DepotTrainSummary $Game.Player
        Say ('    Bahnhof-Joker: ' + $stationStatus + '   |   Billet-Compliance-Stufe: ' + $Game.Player.InspectorUpgrade)
        Show-RecentLog $Game

        Show-Subsection 'WAGEN KAUFEN'
        Show-DepotOption '1' '2. Klasse' ('CHF ' + $secondClassPrice) 'Viele Passagiere und HP; wenig Schaden.'
        Show-DepotOption '2' '1. Klasse' ('CHF ' + $firstClassPrice) 'Weniger Plätze; hoher Schaden pro Passagier.'
        Show-DepotOption '3' 'Restaurant' ('CHF ' + $restaurantPrice) 'Produziert 1 Essen pro Kampfrunde.'

        Show-Subsection 'UPGRADES / EVOS'
        Show-DepotOption '4' 'Doppelstock' ('CHF ' + $doubleDeckPrice) '1./2.-Klasse-Wagen: doppelte Kapazität.'
        if ($Game.Player.InspectorUpgrade -lt 3) {
            Show-DepotOption '5' 'Compliance' ('CHF ' + $compliancePrice) 'Weniger ungültige Tickets und Strafrisiko.'
        }
        else {
            Show-DepotOption '5' 'Compliance' 'MAXIMUM' 'Bereits vollständig verbessert.'
        }
        if ($Game.StationUnlocked) {
            Show-DepotOption '6' 'Bahnhof-Joker' 'FREI' 'Bereits freigeschaltet.'
        }
        else {
            Show-DepotOption '6' 'Bahnhof-Joker' ('CHF ' + $stationJokerPrice) 'Stationsaktionen an Bahnhof-Etappen.'
        }
        if ($nextEvolution.Available) {
            Show-DepotOption '7' 'Zug-Evolution' ('CHF ' + $nextEvolution.Cost) $nextEvolution.Label
            Say ('        ' + $nextEvolution.Description)
        }
        else {
            Show-DepotOption '7' 'Zug-Evolution' 'MAXIMUM' 'Höchste Zugkategorie erreicht.'
        }

        Show-Subsection 'VERSORGUNG / PERSONEN'
        Show-DepotOption '8' 'Service' 'GRATIS' 'HP, Energie, Wagen und Standard-Passagiere.'
        Show-DepotOption '9' 'Schülergruppe' ('CHF ' + $schoolGroupPrice) 'Personen-Item für 2.-Klasse-Wagen.'
        Show-DepotOption 'A' 'VIP-Gruppe' ('CHF ' + $vipGroupPrice) 'Personen-Item für 1.-Klasse-Wagen.'

        Say ''
        Show-MenuOption 'D' 'Wagendetails anzeigen'
        Show-MenuOption '0' 'Zurück zum Hauptmenü'
        Say ''
        $choice = Read-Choice '  Depot'
        switch ($choice) {
            '1' {
                if (Buy-Item $Game $secondClassPrice) {
                    Attach-Wagon $Game.Player (New-Wagon 'Second')
                    $message = '2.-Klasse-Wagen gekauft.'
                    Say $message
                    Add-GameLog $Game $message
                }
            }
            '2' {
                if (Buy-Item $Game $firstClassPrice) {
                    Attach-Wagon $Game.Player (New-Wagon 'First')
                    $message = '1.-Klasse-Wagen gekauft.'
                    Say $message
                    Add-GameLog $Game $message
                }
            }
            '3' {
                if (Buy-Item $Game $restaurantPrice) {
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
                            if (Buy-Item $Game $doubleDeckPrice) {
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
                    if (Buy-Item $Game $compliancePrice) {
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
                elseif (Buy-Item $Game $stationJokerPrice) {
                    $Game.StationUnlocked = $true
                    $message = 'Bahnhof-Joker freigeschaltet!'
                    Say $message
                    Add-GameLog $Game $message
                }
            }
            '7' {
                # Preis, naechste Kategorie und Name stammen aus Zugtypen.psd1.
                if ($nextEvolution.Available) {
                    if (Buy-Item $Game $nextEvolution.Cost) {
                        $Game.Player.Category = $nextEvolution.NextCategory
                        $Game.Player.Name = $nextEvolution.NewName
                        $message = $nextEvolution.BuyMessage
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
                if (Buy-Item $Game $schoolGroupPrice) {
                    $Game.Player.SchoolGroups++
                    $message = 'Schülergruppe ins Inventar gelegt.'
                    Say $message
                    Add-GameLog $Game $message
                }
            }
            'A' {
                if (Buy-Item $Game $vipGroupPrice) {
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
