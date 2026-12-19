#requires -Version 5.1
<#
DepotMenü.ps1 - Depot-Menü
Zeigt Shop, Evolutionen und Versorgung an und verarbeitet die Auswahl.

Diese Implementierungsdatei wird von Depot.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# New-DepotOption: Enthaelt die vier Werte einer Depot-Auswahl.
# Dieser Datensatz ist nur fuer die Anzeige. Kaufregeln stehen weiter unten.
function New-DepotOption([string]$Key, [string]$Name, [string]$PriceText, [string]$Description) {
    return [pscustomobject]@{
        Taste   = '[' + $Key + ']'
        Artikel = $Name
        Preis   = $PriceText
        Wirkung = $Description
    }
}


# Show-DepotOptions: Keine Tabelle! Dieselben [Taste]-Zeilen wie frueher,
# aber dynamisch und ueber alle Shop-Kategorien einheitlich ausgerichtet.
function Show-DepotOptions([object[]]$Options, [object[]]$AllOptions) {
    Show-MenuOptions -Options $Options -WidthOptions $AllOptions
}


# Shop-Loop: Nur die Kaufseite, nicht mehr der Depot-Hub.
# Jeder Kauf prüft das Guthaben über Buy-Item. Im Anschluss an die Auswahl
# wird gespeichert. Der kostenlose Service wird bewusst manuell ausgefuehrt.
function Shop-Loop($Game) {
    while ($true) {
        $nextEvolution = Get-NextTrainEvolution $Game.Player

        # Einmal pro Menueaufbau aus den Datentabellen lesen.
        $secondClass = Get-WagonDefinition 'Second'
        $secondClassPrice = [int]$secondClass.Price
        $firstClass = Get-WagonDefinition 'First'
        $firstClassPrice = [int]$firstClass.Price
        $restaurant = Get-WagonDefinition 'Restaurant'
        $restaurantPrice = [int]$restaurant.Price
        $doubleDeckPrice = [int]$script:DepotUpgrades.Doppelstock.Price
        $compliancePrice = [int]$script:DepotUpgrades.Compliance.Price
        $stationJokerPrice = [int]$script:DepotUpgrades.BahnhofJoker.Price
        $maxComplianceLevel = [int]$script:DepotUpgrades.Compliance.MaxLevel
        $schoolGroup = Get-PassengerItemDefinition 'S'
        $schoolGroupPrice = [int]$schoolGroup.Price
        $vipGroup = Get-PassengerItemDefinition 'V'
        $vipGroupPrice = [int]$vipGroup.Price

        $stationStatus = if ($Game.StationUnlocked) {
            'Freigeschaltet'
        }
        else {
            'Gesperrt'
        }

        Clear-ScreenSafe
        Show-Section 'DEPOT - SHOP'
        Show-DepotTrainSummary $Game.Player
        Show-InlineFields -Fields @(
            ('Bahnhof-Joker: {0}' -f $stationStatus)
            ('Billet-Compliance-Stufe: {0}' -f $Game.Player.InspectorUpgrade)
        )
        Show-RecentLog $Game

        # Anzeige-Daten fuer alle Kategorien zuerst aufbauen.
        # Die Preise stammen unveraendert aus ihren Definitionstabellen.
        # Lange Erklaerungen werden nicht abgekuerzt, sondern umgebrochen.
        $wagonOptions = @(
            New-DepotOption '1' '2. Klasse' ('CHF ' + $secondClassPrice) ([string]$secondClass.ShopDescription)
            New-DepotOption '2' '1. Klasse' ('CHF ' + $firstClassPrice) ([string]$firstClass.ShopDescription)
            New-DepotOption '3' 'Restaurant' ('CHF ' + $restaurantPrice) ([string]$restaurant.ShopDescription)
        )

        $upgradeOptions = @()
        $upgradeOptions += New-DepotOption '4' 'Doppelstock' ('CHF ' + $doubleDeckPrice) ([string]$script:DepotUpgrades.Doppelstock.ShopDescription)

        if ($Game.Player.InspectorUpgrade -lt $maxComplianceLevel) {
            $upgradeOptions += New-DepotOption '5' 'Compliance' ('CHF ' + $compliancePrice) ([string]$script:DepotUpgrades.Compliance.ShopDescription)
        }
        else {
            $upgradeOptions += New-DepotOption '5' 'Compliance' 'MAXIMUM' 'Bereits vollständig verbessert.'
        }

        if ($Game.StationUnlocked) {
            $upgradeOptions += New-DepotOption '6' 'Bahnhof-Joker' 'FREI' 'Bereits freigeschaltet.'
        }
        else {
            $upgradeOptions += New-DepotOption '6' 'Bahnhof-Joker' ('CHF ' + $stationJokerPrice) ([string]$script:DepotUpgrades.BahnhofJoker.ShopDescription)
        }

        if ($nextEvolution.Available) {
            $evolutionDescription = $nextEvolution.Label + ' - ' + $nextEvolution.Description
            $upgradeOptions += New-DepotOption '7' 'Zug-Evolution' ('CHF ' + $nextEvolution.Cost) $evolutionDescription
        }
        else {
            $upgradeOptions += New-DepotOption '7' 'Zug-Evolution' 'MAXIMUM' 'Maximalstufe bereits erreicht.'
        }

        $supplyOptions = @(
            New-DepotOption '9' 'Schülergruppe' ('CHF ' + $schoolGroupPrice) ([string]$schoolGroup.ShopDescription)
            New-DepotOption 'A' 'VIP-Gruppe' ('CHF ' + $vipGroupPrice) ([string]$vipGroup.ShopDescription)
        )

        # Gemeinsame Maximalbreiten verhindern verschobene [Taste]-Eintraege,
        # auch zwischen WAGEN, UPGRADES und VERSORGUNG.
        $allOptions = @($wagonOptions) + @($upgradeOptions) + @($supplyOptions)

        Show-Subsection 'WAGEN KAUFEN'
        Show-DepotOptions $wagonOptions $allOptions

        Show-Subsection 'UPGRADES / EVOS'
        Show-DepotOptions $upgradeOptions $allOptions

        Show-Subsection 'VERSORGUNG / PERSONEN'
        Show-DepotOptions $supplyOptions $allOptions

        Say ''
        Show-MenuOption 'D' 'Wagendetails anzeigen'
        Show-MenuOption '0' 'Zurück zum Depot'
        Say ''
        $choice = Read-Choice '  Depot'
        switch ($choice) {
            '1' {
                if (Buy-Item $Game $secondClassPrice) {
                    $Game.Player.OwnedWagons = @($Game.Player.OwnedWagons) + @(New-Wagon 'Second')
                    $message = '2.-Klasse-Wagen gekauft. Im Wagenbestand; im Builder montieren.'
                    Say $message
                    Add-GameLog $Game $message
                }
            }
            '2' {
                if (Buy-Item $Game $firstClassPrice) {
                    $Game.Player.OwnedWagons = @($Game.Player.OwnedWagons) + @(New-Wagon 'First')
                    $message = '1.-Klasse-Wagen gekauft. Im Wagenbestand; im Builder montieren.'
                    Say $message
                    Add-GameLog $Game $message
                }
            }
            '3' {
                if (Buy-Item $Game $restaurantPrice) {
                    $Game.Player.OwnedWagons = @($Game.Player.OwnedWagons) + @(New-Wagon 'Restaurant')
                    $message = 'Restaurantwagen gekauft. Im Wagenbestand; im Builder montieren.'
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
                        }
                    }
                    else {
                        Say 'Ungültige Wagennummer.'
                    }
                }
                else {
                    Say 'Bitte eine Wagennummer eingeben.'
                }
            }
            '5' {
                if ($Game.Player.InspectorUpgrade -lt $maxComplianceLevel) {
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
                }
            }
            '6' {
                if ($Game.StationUnlocked) {
                    Say 'Schon freigeschaltet.'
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
                }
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
                # Effekte stehen unter der Wagenliste als beschriftete Zeilen.
                # Auch hier bleibt die vollstaendige Beschreibung sichtbar.
                Show-WagonGrid $Game.Player
                Say ''
                $wagonNumber = 1
                foreach ($wagon in @($Game.Player.Wagons)) {
                    Show-InlineFields -Fields @(
                        ('Wagen {0}: {1}' -f $wagonNumber, (Wagon-EffectText $wagon))
                    )
                    $wagonNumber++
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
        # Alle Kaufaktionen zeigen ihr Ergebnis bis ENTER: sonst verschwinden
        # Erfolgsmeldungen und Kostenfehler beim direkten Neuzeichnen.
        # Details, Zurück und ungültige Tasten besitzen bereits eigene Abläufe.
        Save-Game $Game
        if ($choice -in @('1', '2', '3', '4', '5', '6', '7', '9', 'A')) {
            Pause-Info 'Zurück zum Shop: ENTER'
        }
    }
}
