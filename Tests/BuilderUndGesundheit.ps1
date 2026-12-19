#requires -Version 5.1
<#
BuilderUndGesundheit.ps1 - Regressionstests fuer v1.7.

Keine Tastatureingaben, keine GUI und kein API-Zugriff erforderlich.
Die Regeln werden mit deterministischen Testzuegen geprueft.
#>

function Run-BuilderAndHealthTests {
    Show-Subsection 'REGRESSIONSTESTS V1.7 - BUILDER UND WAGEN-HP'

    # Normale Treffer duerfen den Angriff nicht schrittweise verringern.
    $front = New-Wagon 'Second' 1 20
    $rear = New-Wagon 'First' 1 20
    $train = New-Train 'Testzug' 'S' @($front, $rear)
    $originalAttack = (Get-Stats $train).Attack
    $rearHP = [int]$rear.HP
    $initialHP = [int]$train.HP

    [void](Add-WagonDamage $train 5)
    Assert-True (
        ($front.HP -eq 35) -and
        ($rear.HP -eq $rearHP) -and
        ($train.HP -eq ($initialHP - 5)) -and
        ((Get-Stats $train).Attack -eq $originalAttack)
    ) 'Wagen-HP: Treffer landen vorne; Angriff bleibt bei Teil-HP unveraendert'

    # Bei 0 HP entgleist der Frontwagen; der naechste ist neues Ziel.
    [void](Add-WagonDamage $train 35)
    Assert-True (
        ($front.HP -eq 0) -and $front.Derailed -and
        ($rear.HP -eq $rearHP) -and
        ((Get-Stats $train).Attack -lt $originalAttack)
    ) 'Wagen-HP: Entgleisung deaktiviert die Werte des Wagens'

    [void](Add-WagonDamage $train 4)
    Assert-True (
        ($rear.HP -eq ($rearHP - 4)) -and
        ($train.HP -eq ($rearHP - 4))
    ) 'Wagen-HP: Naechster Treffer erreicht den naechsten aktiven Wagen'

    # Der Supportwagen erhaelt einen eigenen HP-Abschnitt.
    $restaurant = New-Wagon 'Restaurant'
    Assert-True (
        ($restaurant.HP -gt 0) -and
        ($restaurant.HP -eq (Get-WagonMaximumHP $restaurant))
    ) 'Wagen-HP: Restaurant hat eigene Schutz-HP ohne Passagiere'

    # Ein neuer Kauf geht in den Bestand; der Builder montiert den Wagen.
    $game = New-Game (Offline-Route)
    $initialCount = @($game.Player.Wagons).Count
    $newWagon = New-Wagon 'Second'
    $game.Player.OwnedWagons = @($game.Player.OwnedWagons) + @($newWagon)
    Assert-True (
        (@($game.Player.Wagons).Count -eq $initialCount) -and
        (@($game.Player.OwnedWagons).Count -eq 1)
    ) 'Builder: Gekaufte Wagen sind zuerst im Bestand, nicht automatisch montiert'

    $mounted = Equip-OwnedWagon $game.Player 0
    Assert-True (
        $mounted -and
        (@($game.Player.Wagons).Count -eq ($initialCount + 1)) -and
        (@($game.Player.OwnedWagons).Count -eq 0)
    ) 'Builder: Montieren verschiebt den gekauften Wagen in die Formation'

    $moved = Move-Wagon $game.Player 3 0
    Assert-True (
        $moved -and
        ($game.Player.Wagons[0].Id -eq $newWagon.Id)
    ) 'Builder: Reihenfolge kann geaendert werden und bestimmt die Front'

    $stored = Store-Wagon $game.Player 0
    Assert-True (
        $stored -and
        (@($game.Player.Wagons).Count -eq $initialCount) -and
        (@($game.Player.OwnedWagons).Count -eq 1) -and
        ($game.Player.OwnedWagons[0].Id -eq $newWagon.Id)
    ) 'Builder: Abmontieren erhaelt den Wagen im Eigentum'

    $single = New-Train 'Einzelzug' 'S' @((New-Wagon 'Second'))
    Assert-True (-not (Store-Wagon $single 0)) 'Builder: Letzter Personenwagen bleibt montiert'

    # Ein leerer Wagenbestand kann keine aktiven Wagen ueberholen.
    Assert-True (-not (Move-Wagon $game.Player -1 0)) 'Builder: Ungueltige Position wird abgelehnt'

    # Service ist weiterhin kostenlos und jetzt in vier Aktionen aufgeteilt.
    [void](Add-WagonDamage $game.Player 10)
    $money = $game.Player.Money
    [void](Repair-WagonsAtDepot $game)
    Assert-True (
        ($game.Player.HP -eq (Get-Stats $game.Player).MaxHP) -and
        ($game.Player.Money -eq $money)
    ) 'Service: Wagenreparatur stellt HP kostenlos wieder her'

    $game.Player.Energy = 0
    [void](Refill-EnergyAtDepot $game)
    Assert-True (
        ($game.Player.Energy -eq $game.Player.MaxEnergy) -and
        ($game.Player.Money -eq $money)
    ) 'Service: Energie kann separat aufgefuellt werden'

    # Alten Save ohne Wagen-HP und Bestand migrieren.
    $oldGame = New-Game (Offline-Route)
    $oldMaximum = [int]$oldGame.Player.HP - 20
    $oldGame.Player.HP = $oldMaximum
    $oldGame.Player.PSObject.Properties.Remove('OwnedWagons')
    foreach ($wagon in @($oldGame.Player.Wagons)) {
        $wagon.PSObject.Properties.Remove('HP')
    }
    [void](Update-SaveSchema $oldGame)
    Assert-True (
        ($null -ne $oldGame.Player.PSObject.Properties['OwnedWagons']) -and
        (@($oldGame.Player.OwnedWagons).Count -eq 0) -and
        ($oldGame.Player.HP -eq (Get-Stats $oldGame.Player).MaxHP) -and
        (@($oldGame.Player.Wagons | Where-Object { $null -eq $_.PSObject.Properties['HP'] }).Count -eq 0)
    ) 'Save-Migration: Alte volle Zuege bleiben voll; Wagen erhalten HP und Bestand'

    # Vollstaendige JSON-Runde mit eigener Datei und dem neuen Wagenbestand.
    $oldSavePath = Get-SaveFile
    $testPath = Join-Path ([System.IO.Path]::GetTempPath()) (
        'sbb-jrpg-v17-' + [guid]::NewGuid().ToString('N') + '.json'
    )
    try {
        Set-SaveFile $testPath
        Save-Game $game
        $reloaded = Load-Game
        Assert-True (
            ($null -ne $reloaded) -and
            (@($reloaded.Player.OwnedWagons).Count -eq 1) -and
            (@($reloaded.Player.Wagons).Count -eq $initialCount) -and
            ($reloaded.Player.OwnedWagons[0].Id -eq $newWagon.Id) -and
            ($reloaded.Player.HP -eq $game.Player.HP)
        ) 'Speichern: Wagenbestand, Konfiguration und segmentierte HP bleiben erhalten'
    }
    finally {
        if ($oldSavePath) { Set-SaveFile $oldSavePath }
        Remove-Item -LiteralPath $testPath -Force -ErrorAction SilentlyContinue
    }
}
