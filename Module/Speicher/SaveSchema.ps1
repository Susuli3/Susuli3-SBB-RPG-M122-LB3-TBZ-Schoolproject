#requires -Version 7.6
<#
SaveSchema.ps1 - Kompatibilitaet alter Spielstaende
Ergaenzt fehlende Eigenschaften ohne bestehende Werte zu überschreiben.

Diese Implementierungsdatei wird von Speicher.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Update-SaveSchema: Alte Spielstände besitzen neue Eigenschaften noch nicht.
# Add-Member ergänzt sie ohne die bestehenden Wagons, Käufe oder Werte zu verändern.
# Auch neue Test-Spielobjekte können diese Funktion sicher aufrufen.
function Update-SaveSchema($Game) {
    [void](Initialize-EconomyState $Game)
    # Bestehende Saves erhalten keinen erzwungenen neuen Tutorialstart.
    if ($null -eq $Game.PSObject.Properties['TutorialSeen']) {
        $Game | Add-Member -NotePropertyName TutorialSeen -NotePropertyValue $true
    }
    if ($null -eq $Game.PSObject.Properties['LastBattleSettlement']) {
        $Game | Add-Member -NotePropertyName LastBattleSettlement -NotePropertyValue $null
    }
    if ($null -eq $Game.PSObject.Properties['ReturnToDepot']) {
        $Game | Add-Member -NotePropertyName ReturnToDepot -NotePropertyValue $false
    }
    if ($null -eq $Game.PSObject.Properties['EnemyEventLog']) {
        $Game | Add-Member -NotePropertyName EnemyEventLog -NotePropertyValue @()
    }
    if ($null -eq $Game.PSObject.Properties['EventLog']) {
        $Game | Add-Member -NotePropertyName EventLog -NotePropertyValue @()
    }
    # V2: die alten kaufbaren Passagier-Items werden entfernt. Bereits
    # bezahlte Exemplare gehen nicht verloren, sondern werden einmalig
    # zum vormaligen Kaufpreis in CHF zurückerstattet.
    if ($null -eq $Game.PSObject.Properties['LegacyPassengerItemsRefunded']) {
        $refund = [int]$Game.Player.SchoolGroups * 12 + [int]$Game.Player.VIPGroups * 15
        $Game.Player.Money = [int]$Game.Player.Money + $refund
        $Game.Player.SchoolGroups = 0
        $Game.Player.VIPGroups = 0
        $Game | Add-Member -NotePropertyName LegacyPassengerItemsRefunded -NotePropertyValue $true
    }
    # v0.7: Gekaufte Wagen werden separat von der aktiven Formation verwaltet.
    # Ein altes Save besitzt diesen Bestand nicht: alle alten Wagen bleiben
    # am Zug, es wird kein Kauf und keine Person entfernt.
    $trains = @($Game.Player)
    if ($null -ne $Game.Battle -and $null -ne $Game.Battle.Enemy) {
        $trains += $Game.Battle.Enemy
    }
    foreach ($train in $trains) {
        if ($null -eq $train) { continue }
        # V2: alte Spielstände behalten alle Personen und gekauften Wagen.
        foreach ($field in @{
            InspectorUsedSegment = -1
            VIPAbilityCooldown = 0
            ChaosAbilityCooldown = 0
            VIPBoostAttacks = 0
            FirstClassDisruptionAttacks = 0
        }.GetEnumerator()) {
            if ($null -eq $train.PSObject.Properties[$field.Key]) {
                $train | Add-Member -NotePropertyName $field.Key -NotePropertyValue $field.Value
            }
        }
        foreach ($wagon in @($train.Wagons) + @($train.OwnedWagons)) {
            if ($null -eq $wagon -or $null -ne $wagon.PSObject.Properties['PersistentInvalidTickets']) { continue }
            $wagon | Add-Member -NotePropertyName PersistentInvalidTickets -NotePropertyValue 0
        }
        if ($null -eq $train.PSObject.Properties['OwnedWagons']) {
            $train | Add-Member -NotePropertyName OwnedWagons -NotePropertyValue @()
        }

        $legacyHealth = @($train.Wagons | Where-Object {
            $null -eq $_.PSObject.Properties['HP']
        }).Count -gt 0

        if ($legacyHealth) {
            $previousHitPoints = [int]$train.HP
            # Frueher besass das Restaurant keine eigenen HP. Der Anteil
            # des alten Zug-HP-Maximums wird auf das neue Wagen-Maximum
            # abgebildet: Ein zuvor voller Zug bleibt dadurch voll.
            $previousMaximum = 0.0
            foreach ($wagon in @($train.Wagons)) {
                if ($wagon.Derailed -or $wagon.Kind -eq 'Restaurant') { continue }
                $definition = Get-WagonDefinition ([string]$wagon.Kind)
                if ($null -ne $definition) {
                    $previousMaximum += [int]$wagon.Passengers *
                        [double]$definition.HitPointsPerPassenger
                }
            }
            $previousMaximum = [Math]::Max(1, [int][Math]::Ceiling($previousMaximum))
            $newMaximum = (Get-Stats $train).MaxHP
            $ratio = [Math]::Min(1.0, $previousHitPoints / [double]$previousMaximum)
            $migratedHitPoints = [int][Math]::Round($ratio * $newMaximum)

            foreach ($wagon in @($train.Wagons)) {
                Initialize-WagonHealth $wagon
            }
            Set-TrainHealth $train $migratedHitPoints
        }
        else {
            [void](Sync-TrainHealth $train)
        }
        foreach ($wagon in @($train.OwnedWagons)) {
            Initialize-WagonHealth $wagon
        }
    }
    if ($null -ne $Game.Battle -and $null -eq $Game.Battle.PSObject.Properties['Performance']) {
        # Ein alter angefangener Kampf erhaelt einen konsistenten Snapshot.
        $performance = New-PerformanceRecord $Game $Game.Battle.Enemy $false
        $Game.Battle | Add-Member -NotePropertyName Performance -NotePropertyValue $performance
    }
    if ($null -ne $Game.Battle) {
        if ($null -eq $Game.Battle.PSObject.Properties['TurnStarted']) {
            $Game.Battle | Add-Member -NotePropertyName TurnStarted -NotePropertyValue 0
        }
        if ($null -eq $Game.Battle.PSObject.Properties['Phase']) {
            # Alte Saves können nicht zwischen einem bereits ausgeführten
            # Spielerzug und einer bloss geöffneten Aktionsauswahl unterscheiden.
            $legacyPhase = if ($Game.Battle.TurnStarted -eq $Game.Battle.Turn) {
                'AwaitingPlayer'
            } else { 'RoundStart' }
            $Game.Battle | Add-Member -NotePropertyName Phase -NotePropertyValue $legacyPhase
        }
    }
    return $Game
}
