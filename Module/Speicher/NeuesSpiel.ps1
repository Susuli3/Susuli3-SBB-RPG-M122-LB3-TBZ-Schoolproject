#requires -Version 7.6
<#
NeuesSpiel.ps1 - Neuer Spielstand
Initialisiert den Spieler, die Strecke und den Kampffortschritt.

Diese Implementierungsdatei wird von Speicher.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# New-Game: Erzeugt ein neues Spiel mit Startzug, Geld, Route, Level und leeren Kämpfen.
function New-Game($Route) {
    $player = New-Train 'S-Bahn Helvetia' 'S' @((New-Wagon 'Second'), (New-Wagon 'First'), (New-Wagon 'Restaurant')) $true
    $player.Money = 0
    foreach ($wagon in $player.Wagons) {
        $wagon | Add-Member -NotePropertyName StarterWagon -NotePropertyValue $true
    }
    $game = [pscustomobject]@{
        Version = 1
        Player = $player
        Route = $Route
        StageIndex = 0
        InRun = $false
        Battle = $null
        StationUnlocked = $false
        Level = 1
        XP = 0
        Wins = 0
        Losses = 0
        Ending = ''
        EventLog = @()
        EnemyEventLog = @()
        ReturnToDepot = $false
        TutorialSeen = $false
    }
    [void](Initialize-EconomyState $game)
    return $game
}
