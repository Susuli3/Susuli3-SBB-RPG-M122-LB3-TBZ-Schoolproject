#requires -Version 7.6
# Eine Kamera für die gesamte Karte. Die Auswahl wird eingegrenzt, das
# Streckennetz bleibt für Verbindungen über die Kantonsgrenze vollständig.
function Get-WorldMapView {
    param($Network, [string]$Focus, [ValidateRange(0,2)][int]$Depth = 0)
    $anchor = $Network.Stations[$Focus]
    $view = [pscustomobject]@{
        Depth = $Depth
        Stations = $Network.Stations
        Left = 0.0
        Top = 0.0
        SpanX = 119.0
        SpanY = 47.0
        Title = Get-GameText 'Weltkarte.Titel'
    }
    if ($Depth -eq 0) { return $view }

    $view.Title += '  /  Kt. ' + $anchor.Canton
    if ($Depth -eq 2) { $view.Title += '  /  ' + $anchor.City }
    $view.Stations = [ordered]@{}
    foreach ($stop in $Network.Stations.Values) {
        if ($stop.Canton -ne $anchor.Canton) { continue }
        if ($Depth -eq 2 -and $stop.City -ne $anchor.City) { continue }
        $view.Stations[$stop.Id] = $stop
    }

    # Den ganzen Kanton einpassen, damit der Ausschnitt beim Wechsel des
    # Bahnhofs ruhig bleibt. Bei einem einzigen Halt bleibt die Umgebung sichtbar.
    $x = $view.Stations.Values | Measure-Object X -Minimum -Maximum
    $y = $view.Stations.Values | Measure-Object Y -Minimum -Maximum
    $minimum = if ($Depth -eq 1) { 40.0 } else { 16.0 }
    $ratio = 119.0 / 47
    $view.SpanX = [Math]::Max($minimum, [Math]::Max(
        $x.Maximum - $x.Minimum + 14, ($y.Maximum - $y.Minimum + 6) * $ratio))
    $view.SpanY = $view.SpanX / $ratio
    $view.Left = [Math]::Clamp(($x.Minimum + $x.Maximum - $view.SpanX) / 2, 0.0, 119 - $view.SpanX)
    $view.Top = [Math]::Clamp(($y.Minimum + $y.Maximum - $view.SpanY) / 2, 0.0, 47 - $view.SpanY)
    return $view
}

# Zwischenbilder verwenden die engere Auswahl. So bleiben Halte der
# Nachbarkantone im Hintergrund, bis die Übersicht wieder sichtbar ist.
function Get-WorldMapTransition {
    param($From, $To)
    $inner = if ($To.Depth -gt $From.Depth) { $To } else { $From }
    foreach ($fraction in 0.35, 0.72) {
        $camera = $inner.PSObject.Copy()
        foreach ($key in 'Left','Top','SpanX','SpanY') {
            $camera.$key = $From.$key + ($To.$key - $From.$key) * $fraction
        }
        $camera
    }
}

# Kompatibilität für ältere Aufrufer. Nur die Weltkarte liest Tasten ein.
function Read-AtlasStation {
    param($Network, $Access, [string]$Focus, [string]$Start = '', [hashtable]$Plans = @{})
    Read-WorldMapStation $Network $Access $Focus $Start $Plans -PickOnly
}
