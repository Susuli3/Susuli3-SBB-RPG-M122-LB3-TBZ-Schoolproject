#requires -Version 5.1
<#
NeuesSpiel.ps1 - Einfaches JSON-Speichern, alte Saves und Backups. Eigenes Modul-State für Save-Pfad.
Diese Datei wird nur von Speicher.psm1 geladen. Nicht direkt starten.
#>

# New-Game: Erzeugt ein neues Spiel mit Startzug, Geld, Route, Level und leeren Kämpfen.
function New-Game($Route) {
    $player = New-Train 'S-Bahn Helvetia' 'S' @((New-Wagon 'Second'), (New-Wagon 'First'), (New-Wagon 'Restaurant')) $true
    $player.Money = 120
    [pscustomobject]@{
        Version = 1; Player = $player; Route = $Route
        StageIndex = 0; InRun = $false; Battle = $null
        StationUnlocked = $false; Level = 1; XP = 0; Wins = 0; Losses = 0
        Ending = ''; EventLog = @(); EnemyEventLog = @(); ReturnToDepot = $false
    }
}

