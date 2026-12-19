#requires -Version 7.6
# railML 2.x, genau ein Zugteil mit planmässigen Zeiten. Die Beispielwoche
# dient nur der Differenzbildung. Tageswechsel stehen in arrivalDay/departureDay.
function Convert-RailClock($Times, [string]$Field) {
    $clock = $Times.GetAttribute($Field)
    if (-not $clock) { return '' }
    $day = [int]$Times.GetAttribute($Field + 'Day')
    if ($day -lt 0 -or $day -gt 7 -or $clock -notmatch '^([01][0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9]$') {
        throw 'Zeitformat HH:mm:ss und Tag 0 bis 7 erwartet.'
    }
    return ('2000-01-{0:00}T{1}+00:00' -f ($day + 1), $clock)
}

function Import-JrpgTimetable {
    param([string]$Path, $Network, [string[]]$OpenRegions)
    $ErrorActionPreference = 'Stop'
    $xml = Read-JrpgXml $Path
    $uri = $xml.DocumentElement.NamespaceURI
    if ($uri -notmatch '^https?://www\.railml\.org/schemas/2\.[0-9]+$') { throw 'railML 2.x erwartet.' }
    $ns = [System.Xml.XmlNamespaceManager]::new($xml.NameTable)
    $ns.AddNamespace('r',$uri)
    $places = @{}
    foreach ($place in $xml.SelectNodes('/r:railml/r:infrastructure/r:operationControlPoints/r:ocp',$ns)) {
        $places.Add($place.id, $place.GetAttribute('name'))
    }
    $parts = $xml.SelectNodes('/r:railml/r:timetable/r:trainParts/r:trainPart',$ns)
    if ($parts.Count -ne 1) { throw 'Bitte einen einzelnen Zugteil bereitstellen.' }
    $stops = @()
    $ids = @()
    $last = ''
    foreach ($call in $parts[0].SelectNodes('r:ocpsTT/r:ocpTT',$ns)) {
        if ($call.ocpType -eq 'pass') { continue }
        $name = $places[$call.ocpRef]
        $station = $Network.Stations.Values | Where-Object Name -eq $name | Select-Object -First 1
        if (-not $station -or $station.Region -notin $OpenRegions) { throw "Halt unbekannt oder gesperrt ($name)." }
        $time = $call.SelectSingleNode("r:times[@scope='scheduled']", $ns)
        if (-not $time) { throw "Sollzeit fehlt bei $name." }
        $arrival = Convert-RailClock $time 'arrival'
        $departure = Convert-RailClock $time 'departure'
        $turns = 0
        if ($ids.Count) {
            if (-not $arrival -or -not $last -or (Convert-StopTime $arrival) -le (Convert-StopTime $last)) {
                throw "Zeitfolge bei $name prüfen."
            }
            $turns = Get-StopTurnInterval $last $arrival
        }
        if ($arrival -and $departure -and (Convert-StopTime $departure) -lt (Convert-StopTime $arrival)) {
            throw "Abfahrt vor Ankunft in $name."
        }
        $ids += [string]$station.Id
        $stops += New-JourneyStop $station.Name $arrival $departure $turns
        $last = $departure
    }
    if ($ids.Count -lt 2 -or $ids.Count -gt 100 -or $ids[0] -eq $ids[-1]) { throw 'Zwei verschiedene Endpunkte und höchstens 100 Halte erwartet.' }
    $template = New-WorldMapJourney $Network $ids[0] $ids[-1] $OpenRegions
    $route = New-JourneyRoute 'railML · lokaler Fahrplan' $template.Category $stops 0 2 $false
    [pscustomobject]@{ Start=$ids[0]; Destination=$ids[-1]; Route=$route }
}
