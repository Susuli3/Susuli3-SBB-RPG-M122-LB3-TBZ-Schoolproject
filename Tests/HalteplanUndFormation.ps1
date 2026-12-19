#requires -Version 7.6
<#
HalteplanUndFormation.ps1 - Regressionstests fuer v0.8.

Testet die reine Umrechnung synthetischer API-Antworten. Kein echter
HTTP-Zugriff, keine Eingabe und kein Eingriff in Spieler-Savefiles.
#>

function Run-JourneyAndFormationTests {
    Show-Subsection 'REGRESSIONSTESTS V0.8 - HALTEPLAN UND ZUGFORMATION'

    $start = [pscustomobject]@{
        station = [pscustomobject]@{ name = 'Zürich HB' }
        departure = '2026-11-19T12:00:00+01:00'
        arrival = $null
        delay = 4
    }
    $aarau = [pscustomobject]@{
        station = [pscustomobject]@{ name = 'Aarau' }
        arrival = '2026-11-19T12:08:00+01:00'
        departure = '2026-11-19T12:09:00+01:00'
    }
    # Ein Punkt ohne Haltzeit darf kein nutzbarer Bahnhof werden.
    $passingPoint = [pscustomobject]@{
        station = [pscustomobject]@{ name = 'Durchfahrtpunkt' }
        arrival = $null
        departure = $null
    }
    $oltenArrival = [pscustomobject]@{
        station = [pscustomobject]@{ name = 'Olten' }
        arrival = '2026-11-19T12:17:00+01:00'
        departure = $null
    }
    $oltenDeparture = [pscustomobject]@{
        station = [pscustomobject]@{ name = 'Olten' }
        arrival = $null
        departure = '2026-11-19T12:19:00+01:00'
    }
    $bern = [pscustomobject]@{
        station = [pscustomobject]@{ name = 'Bern' }
        arrival = '2026-11-19T12:31:00+01:00'
        departure = $null
    }

    $fixture = [pscustomobject]@{
        sections = @(
            [pscustomobject]@{
                departure = $start
                arrival = $oltenArrival
                journey = [pscustomobject]@{
                    category = 'IR'
                    capacity2nd = 2
                    passList = @($start, $aarau, $passingPoint, $oltenArrival)
                }
            }
            [pscustomobject]@{
                departure = $oltenDeparture
                arrival = $bern
                journey = [pscustomobject]@{
                    category = 'IC'
                    passList = @($oltenDeparture, $bern)
                }
            }
        )
    }

    $route = Convert-ConnectionToJourneyRoute $fixture
    Assert-True (
        (@($route.JourneyStops).Count -eq 4) -and
        ($route.JourneyStops[0].Name -eq 'Zürich HB') -and
        ($route.JourneyStops[1].Name -eq 'Aarau') -and
        ($route.JourneyStops[2].Name -eq 'Olten') -and
        ($route.JourneyStops[3].Name -eq 'Bern') -and
        ($route.OperationDate -eq '2026-11-19')
    ) 'Fahrplan: Alle Halte und Umstiege bleiben in einer Snapshot-Route erhalten'

    Assert-True (
        ($route.JourneyStops[1].TurnsFromPrevious -eq 1) -and
        ($route.JourneyStops[2].TurnsFromPrevious -eq 1) -and
        ($route.JourneyStops[3].TurnsFromPrevious -eq 1) -and ($null -eq $route.PSObject.Properties['BattleTravelTurns'])
    ) 'Fahrplan: Spielzug-Abstaende folgen skalierten Fahrplanminuten'

    # Historische Fahrt ohne Budget prüft den alten Countdown unverändert.
    $route.PSObject.Properties.Remove('BattleTravelTurns')
    $route.JourneyStops[1].TurnsFromPrevious = 2
    $route.JourneyStops[2].TurnsFromPrevious = 2
    $route.JourneyStops[3].TurnsFromPrevious = 3
    $game = New-Game $route
    $game.StationUnlocked = $true
    Start-Battle $game
    Assert-True (
        ($null -ne $game.Battle.Journey) -and
        ($game.Battle.Journey.TurnsToNextStop -eq 2) -and
        ((Get-StationBlockReason $game) -like 'Noch kein Bahnhof*')
    ) 'Bahnhof: Bahnhof-Joker ist vor der Ankunft gesperrt'

    # Runde 1: ein Spieler- und Gegnerzug vergehen.
    [void](Update-JourneyTurn $game)
    $game.Battle.Turn++
    Assert-True (
        ($game.Battle.Journey.TurnsToNextStop -eq 1) -and
        ((Get-StationBlockReason $game) -like 'Noch kein Bahnhof*')
    ) 'Countdown: Nach einer vollen Runde sinkt der Zaehler genau um eins'

    # Runde 2: Aarau wird erreicht; Joker erst in Runde 3 freigegeben.
    $arrival = Update-JourneyTurn $game
    Assert-True (
        ($arrival -like '*Aarau*') -and
        ($game.Battle.Journey.StationWindowTurn -eq 3) -and
        ((Get-StationBlockReason $game) -like 'Noch kein Bahnhof*')
    ) 'Ankunft: Der Bahnhof wird erst in der nächsten Spielerrunde freigegeben'

    $game.Battle.Turn++
    $station = Invoke-StationAction $game 'P'
    Assert-True ($station.Success -and $station.ConsumesTurn) 'Bahnhof-Joker: Ankunft ist eine gültige Aktionsrunde'

    [void](Update-JourneyTurn $game)
    $game.Battle.Turn++
    Assert-True (
        ($game.Battle.Journey.TurnsToNextStop -eq 2) -and
        ((Get-StationBlockReason $game) -like 'Noch kein Bahnhof*')
    ) 'Haltefenster: Nach einem Spielzug geht die Fahrt weiter'

    # Start-/Zielzeiten und Countdown sind reine Speicherdaten. Reload ohne API.
    $oldPath = Get-SaveFile
    $tempFolder = Join-Path ([System.IO.Path]::GetTempPath()) (
        'SBB-JRPG-v18-' + [guid]::NewGuid().ToString('N')
    )
    New-Item -ItemType Directory -Path $tempFolder -Force | Out-Null
    try {
        $tempSave = Join-Path $tempFolder 'journey.json'
        Set-SaveFile $tempSave
        Save-Game $game
        $loaded = Load-Game
        Assert-True (
            ($null -ne $loaded.Battle.Journey) -and
            ($loaded.Battle.Journey.TurnsToNextStop -eq 2) -and
            (@($loaded.Route.JourneyStops).Count -eq 4) -and
            ($loaded.Battle.Turn -eq 4)
        ) 'Save-Snapshot: Halte, Countdown und Kampfrunde werden fortgesetzt'
    }
    finally {
        Set-SaveFile $oldPath
        Remove-Item -LiteralPath $tempFolder -Recurse -Force -ErrorAction SilentlyContinue
    }

    # Die dokumentierte Formation v2 enthaelt numerische Sitzplatzfelder.
    # Sortierung nach Position, ohne Fahrzeug-Duplikate und Fantasieklassen.
    $formation = [pscustomobject]@{
        formations = @(
            [pscustomobject]@{
                formationVehicles = @(
                    [pscustomobject]@{
                        position = 3
                        vehicleIdentifier = [pscustomobject]@{ evn = 'R' }
                        vehicleProperties = [pscustomobject]@{ numberRestaurantSpace = 12 }
                    }
                    [pscustomobject]@{
                        position = 1
                        vehicleIdentifier = [pscustomobject]@{ evn = 'S' }
                        vehicleProperties = [pscustomobject]@{ number2class = 80 }
                    }
                    [pscustomobject]@{
                        position = 2
                        vehicleIdentifier = [pscustomobject]@{ evn = 'F' }
                        vehicleProperties = [pscustomobject]@{ number1class = 40 }
                    }
                    [pscustomobject]@{
                        position = 4
                        vehicleIdentifier = [pscustomobject]@{ evn = 'L' }
                        vehicleProperties = [pscustomobject]@{ number1class = 0; number2class = 0 }
                    }
                )
            }
        )
    }
    $types = @(Convert-FormationResponseToTypes $formation)
    Assert-True (
        ($types.Count -eq 3) -and
        ($types[0] -eq 'Second') -and
        ($types[1] -eq 'First') -and
        ($types[2] -eq 'Restaurant')
    ) 'Formation: Reale Sitzplatzfelder bestimmen Klassen und Wagenreihenfolge'

    $classic = New-Game (Get-OfflineRoute)
    $classic.Battle = [pscustomobject]@{ Enemy = (New-Enemy $classic); Turn = 1 }
    $classic.StationUnlocked = $true
    Assert-True ((Get-StationBlockReason $classic) -eq '') 'Kompatibilitaet: Alte Etappen ohne Countdown bleiben nutzbar'

    $offline = Get-Route $true
    Assert-True (
        (@($offline.JourneyStops).Count -ge 2) -and
        (@($offline.Stages).Count -eq 1) -and
        ((Get-RouteSourceLabel $offline) -eq 'OFFLINE (manuell)')
    ) 'Offline-Modus: Neue Fahrten haben ebenfalls einen gespeicherten Countdown'
}
