#requires -Version 7.6
<#
Billetkontrolle: eine Kontrolle pro Fahrtabschnitt zwischen zwei Halten.
Zufällige Schwarzfahrer werden je Runde neu bestimmt; Klassenchaos-Tickets
bleiben ungültig. Nur wirklich ausgeworfene Personen verursachen CHF-Bussen,
HP- und Angriffsverlust. Die Geldbusse ist prozentual begrenzt.
#>
function Get-InspectorSegment($Game) {
    if ($null -eq $Game -or $null -eq $Game.Battle) { return 0 }
    if ($null -ne $Game.Battle.Journey) {
        return [int]$Game.Battle.Journey.CurrentStopIndex
    }
    return [int]$Game.StageIndex
}

# Die Verfügbarkeit wird vor der Aktion geprüft, damit ein blockierter Versuch keinen Zug verbraucht.
function Get-TicketInspectionBlockReason($Game, $Source) {
    if (-not $Source.Inspector) { return (Get-GameText 'Billetkontrolle.KeinBilletkontrolleurVorhanden') }
    if ($null -ne $Game -and $null -ne $Game.Battle -and
        $null -ne $Game.Battle.Journey -and
        [int]$Game.Battle.Journey.StationWindowTurn -eq [int]$Game.Battle.Turn) {
        return (Get-GameText 'Billetkontrolle.AmBahnhofKeineKontrolleErstAufDem')
    }
    if ([int]$Source.InspectorUsedSegment -eq (Get-InspectorSegment $Game)) {
        return (Get-GameText 'Billetkontrolle.BilletkontrolleurWurdeAufDiesemStreckenabschnittBereitsEingese')
    }
    return ''
}

function Invoke-TicketInspection($Source, $Target, $Game = $null) {
    $reason = Get-TicketInspectionBlockReason $Game $Source
    if ($reason) { return $reason }
    $Source.InspectorUsedSegment = Get-InspectorSegment $Game
    $invalid = 0
    foreach ($wagon in @($Target.Wagons)) {
        if (-not $wagon.Derailed) { $invalid += [int]$wagon.InvalidTickets }
    }
    if ($invalid -le 0) { return (Get-GameText 'Billetkontrolle.BilletkontrolleKeineUngultigenTicketsVorhanden') }
    $passengerCount = [Math]::Max(1, (Get-Stats $Target).Passengers)
    $chance = Limit-GameValue (40 + [int][Math]::Floor(100.0 * $invalid / $passengerCount) -
        ([int]$Target.InspectorUpgrade * 12)) 10 85
    if ((Get-GameRandomNumber 1 100) -gt $chance) {
        return (Get-GameText 'Billetkontrolle.BilletkontrolleKeineVerstosseEntdeckt')
    }
    $maximumFound = [Math]::Min($invalid, 10)
    $numberCaught = Get-GameRandomNumber ([Math]::Min(3,$maximumFound)) $maximumFound
    $ejected = Eject-Passengers $Target $numberCaught
    $fine = Get-InspectionFine $ejected ([int]$Target.Money)
    $Target.Money = [Math]::Max(0, [int]$Target.Money - $fine)
    if ($null -ne $Game -and $null -ne $Game.Battle -and $null -ne $Game.Battle.Performance) {
        if ([object]::ReferenceEquals($Target, $Game.Player)) {
            $Game.Battle.Performance.PlayerEjections = [int]$Game.Battle.Performance.PlayerEjections + $ejected
            $Game.Reputation = [Math]::Max(0, [int]$Game.Reputation - [Math]::Min(5, $ejected))
        }
        else {
            # Ziel ist der Gegner: erfolgreiche Kontrolle ist taktisch relevant.
            $Game.Battle.Performance.EffectiveAbilityUses = [int]$Game.Battle.Performance.EffectiveAbilityUses + 1
        }
    }
    return ((Get-GameText 'Billetkontrolle.Billetkontrolle0SchwarzfahrerAusgeworfenDauerhafterHpAngriffsv') -f $ejected, $fine)
}
