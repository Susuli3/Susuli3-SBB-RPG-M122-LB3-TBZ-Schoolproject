#requires -Version 7.6
<#
Zuganzeigen.ps1 - Zuganzeigen
Formatiert Status, Wagen und Passagiere.

Diese Implementierungsdatei wird von Anzeige.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Format-WagonLabel: Bestehende Anzeige-Funktion fuer alle Spielansichten.
# Die Bezeichnung kommt aus dem Zug-Modul; dort liegen auch die Wagentypen.
function Format-WagonLabel($Wagon) {
    return (Get-WagonLabel $Wagon)
}

# Get-WagonEffectText: Liefert die Beschreibung eines Wagen-Effekts für das Depot.
function Get-WagonEffectText($Wagon) {
    $definition = Get-WagonDefinition ([string]$Wagon.Kind)
    if ($null -eq $definition) {
        return (Get-GameText 'Zuganzeigen.Spezialwagen')
    }

    if ([int]$Wagon.Decks -gt 1 -and $definition.ContainsKey('DoubleDeckDescription')) {
        return [string]$definition.DoubleDeckDescription
    }

    return [string]$definition.EffectDescription
}

# Get-PersonItemDescription: Erklärt die zwei derzeitigen Verbrauchsgegenstände für Passagiergruppen.
function Get-PersonItemDescription([string]$Code) {
    $itemDefinition = Get-PassengerItemDefinition $Code
    if ($null -eq $itemDefinition) {
        return (Get-GameText 'Zuganzeigen.UnbekannterPersonentyp')
    }
    return [string]$itemDefinition.Description
}


# Show-TrainValuesGrid: Die zwei vertrauten Statuszeilen bleiben erhalten.
# Die Abstaende zwischen Feldern werden je nach Fensterbreite berechnet.
function Show-TrainValuesGrid($Train, $Stats) {
    Show-InlineFields -Fields @(
        ((Get-GameText 'Zuganzeigen.Hp01') -f $Train.HP, $Stats.MaxHP)
        ((Get-GameText 'Zuganzeigen.Angriff0') -f $Stats.Attack)
        ((Get-GameText 'Zuganzeigen.Passagiere01') -f $Stats.Passengers, $Stats.Capacity)
    )

    Show-InlineFields -Fields @(
        ((Get-GameText 'Zuganzeigen.Essen0') -f $Train.Food)
        ((Get-GameText 'Zuganzeigen.GuthabenChf0') -f $Train.Money)
    )
}


# Show-WagonGrid: Alle Wagen verwenden DIESELBEN berechneten Spalten.
# Die Wageninformationen werden erst gesammelt und dann gemeinsam ausgerichtet.
function Show-WagonGrid($Train) {
    $wagons = @($Train.Wagons)

    if ($wagons.Count -eq 0) {
        Write-GameMessage (Get-GameText 'Zuganzeigen.KeineWagenVorhanden')
        return
    }

    $wagonRows = @()
    $wagonNumber = 1

    foreach ($wagon in $wagons) {
        $wagonStatus = if ($wagon.Derailed) { (Get-GameText 'Zuganzeigen.Entgleist') } else { (Get-GameText 'Zuganzeigen.Aktiv') }
        $repairText = (Get-GameText 'Zuganzeigen.WagenHp01') -f $wagon.HP, (Get-WagonMaximumHP $wagon)

        if ($wagon.Derailed) {
            $repairText += (Get-GameText 'Zuganzeigen.Wiederanhangen01Aktionen') -f $wagon.RepairProgress, $wagon.RepairNeeded
        }

        $wagonRows += [pscustomobject]@{
            Number     = $wagonNumber
            Name       = (Format-WagonLabel $wagon)
            Passengers = ('{0}/{1}' -f $wagon.Passengers, $wagon.Capacity)
            Status     = $wagonStatus
            Repair     = $repairText
        }

        $wagonNumber++
    }

    foreach ($line in @(Format-WagonRows -Rows $wagonRows)) {
        Write-GameMessage $line
    }
}


# Show-BattleSummary: Kampfstatus mit denselben Statusfeldern wie zuvor.
function Show-BattleSummary($Game, [int]$EnemyAttackPercentage = 100) {
    $player = $Game.Player
    $enemy = $Game.Battle.Enemy
    $playerStats = Get-Stats $player
    $enemyStats = Get-Stats $enemy

    Show-Subsection (Get-GameText 'Zuganzeigen.Kampfstatus')
    if ($player.VIPBoostAttacks -gt 0) {
        Write-GameMessage ((Get-GameText 'Zuganzeigen.VipSponsoringAktivNoch0Angriffe') -f $player.VIPBoostAttacks)
    }
    if ($player.FirstClassDisruptionAttacks -gt 0) {
        Write-GameMessage ((Get-GameText 'Zuganzeigen.KlassenchaosWirktAufDeine1KlasseNoch') -f $player.FirstClassDisruptionAttacks)
    }

    $enemyAttackLabel = (Get-GameText 'Zuganzeigen.Angriff0') -f $enemyStats.Attack
    if ($EnemyAttackPercentage -lt 100) {
        $effectiveAttack = [Math]::Max(1, [int][Math]::Floor($enemyStats.Attack * $EnemyAttackPercentage / 100.0))
        $enemyAttackLabel = (Get-GameText 'Zuganzeigen.Angriff01Von2') -f $effectiveAttack, $EnemyAttackPercentage, $enemyStats.Attack
    }
    $width = Get-DisplayWidth
    $minimumBattleWidth = [Math]::Max(89, 2 * (([Math]::Max(@($player.Wagons).Count,@($enemy.Wagons).Count) + 1) * 16 - 1) + 9)
    # Auch lange Formationen stehen einander gegenüber und brechen je Seite um.
    $sideBySide = $width -ge [Math]::Min(135, $minimumBattleWidth)
    $columnWidth = if ($sideBySide) { [int][Math]::Floor(($width - 9) / 2) } else { $width }
    # Beide Züge erhalten denselben Massstab, auch bei unterschiedlicher Wagenzahl.
    $largestTrain = if (@($player.Wagons).Count -ge @($enemy.Wagons).Count) { $player } else { $enemy }
    $compactArt = Test-CompactTrainArt $largestTrain $columnWidth (Get-DisplayHeight)
    $miniArt = -not $compactArt -and $columnWidth -lt 32
    $playerLines = @(
        (Format-CuiAccent ((Get-GameText 'Zuganzeigen.Du01') -f $player.Name, $player.Category) 'Auswahl')
        (Format-HealthBar 'HP' ([int]$player.HP) ([int]$playerStats.MaxHP) -Styled)
        (Format-InlineFields -MaxWidth $columnWidth -Indent 2 -Fields @(
            ((Get-GameText 'Zuganzeigen.Angriff0') -f $playerStats.Attack)
            ((Get-GameText 'Zuganzeigen.Passagiere01') -f $playerStats.Passengers, $playerStats.Capacity)
            ((Get-GameText 'Zuganzeigen.Essen0') -f $player.Food)
        ))
        ''
        (Format-TrainArt -Train $player -MaxWidth $columnWidth -Compact:$compactArt -Styled -Mini:$miniArt -FacingRight)
    )
    $enemyLines = @(
        (Format-CuiAccent ((Get-GameText 'Zuganzeigen.Gegner01') -f $enemy.Name, $enemy.Category) 'Gegner')
        (Format-HealthBar 'HP' ([int]$enemy.HP) ([int]$enemyStats.MaxHP) -Styled)
        (Format-InlineFields -MaxWidth $columnWidth -Indent 2 -Fields @(
            $enemyAttackLabel
            ((Get-GameText 'Zuganzeigen.Passagiere01') -f $enemyStats.Passengers, $enemyStats.Capacity)
            ((Get-GameText 'Zuganzeigen.Essen0') -f $enemy.Food)
        ))
        ''
        (Format-TrainArt -Train $enemy -MaxWidth $columnWidth -Compact:$compactArt -Styled -Mini:$miniArt -Enemy)
    )
    if ($sideBySide) {
        foreach ($line in @(Format-CuiColumns -Left $playerLines -Right $enemyLines -MaxWidth $width -MinimumColumnWidth 40)) { Write-GameMessage $line }
    }
    else {
        foreach ($line in $playerLines) { Write-GameMessage $line }
        Write-GameMessage ''
        foreach ($line in $enemyLines) { Write-GameMessage $line }
    }
    Write-GameMessage ''

}


# Show-DepotTrainSummary: Zugansicht und Depot nutzen dieselben Wagenzeilen.
function Show-DepotTrainSummary($Train) {
    $stats = Get-Stats $Train

    Show-Subsection (Get-GameText 'Zuganzeigen.DeinZug')
    Write-GameMessage ('    {0} [{1}]' -f $Train.Name, $Train.Category)
    Show-TrainValuesGrid $Train $stats
    Show-TrainArt $Train
    Show-WagonGrid $Train

    if ($stats.Overcrowded -gt 0) {
        Write-GameMessage ((Get-GameText 'Zuganzeigen.Uberfullung0PassagiereAngriffsAbwehrmalus') -f $stats.Overcrowded)
    }
}


# Show-Train: Detaillierte Anzeige verwendet dieselben Status- und Wagenfunktionen.
function Show-Train($Train) {
    $stats = Get-Stats $Train

    Write-GameMessage ('    {0} [{1}]' -f $Train.Name, $Train.Category)
    Show-TrainValuesGrid $Train $stats

    if ($stats.Overcrowded -gt 0) {
        Write-GameMessage ((Get-GameText 'Zuganzeigen.Uberfullt0PassagiereAngriffsAbwehrmalus') -f $stats.Overcrowded)
    }

    Write-GameMessage ''
    Write-GameMessage (Get-GameText 'Zuganzeigen.Wagen')
    Show-TrainArt $Train
    Show-WagonGrid $Train
}



# Show-QuickTrainSummary: Nur für die nächste Entscheidung nötige Werte.
# Die ausführliche Formation ist weiter unter Zugstatus/Builder verfügbar.
function Show-QuickTrainSummary($Train) {
    $stats = Get-Stats $Train
    $width = Get-DisplayWidth
    $minimumBattleWidth = [Math]::Max(89, 2 * (([Math]::Max(@($player.Wagons).Count,@($enemy.Wagons).Count) + 1) * 16 - 1) + 9)
    $sideBySide = $width -ge $minimumBattleWidth
    $columnWidth = if ($sideBySide) { [int][Math]::Floor(($width - 9) / 2) } else { $width }
    $statusLines = @(
        ((Get-GameText 'Zuganzeigen.0Chf1Energie23') -f $Train.Name, $Train.Money)
        (Format-HealthBar 'HP' ([int]$Train.HP) ([int]$stats.MaxHP) -Styled)
        ((Get-GameText 'Zuganzeigen.Angriff0Passagiere12Wagen3') -f $stats.Attack, $stats.Passengers, $stats.Capacity, @($Train.Wagons).Count)
    )
    $trainLines = @(Format-TrainArt -Train $Train -MaxWidth $columnWidth -Compact:(Test-CompactTrainArt $Train $columnWidth (Get-DisplayHeight)) -Styled -Mini:((Get-DisplayHeight) -lt 34))
    foreach ($line in @(Format-CuiColumns -Left $statusLines -Right $trainLines -MaxWidth $width -MinimumColumnWidth 40)) { Write-GameMessage $line }
}
