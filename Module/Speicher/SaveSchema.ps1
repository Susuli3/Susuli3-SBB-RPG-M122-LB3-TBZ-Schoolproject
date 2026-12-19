# SaveSchema: internes Kapitel von Speicher.psm1 (nicht direkt starten).

# Update-SaveSchema: Alte Spielstände besitzen neue Eigenschaften noch nicht.
# Add-Member ergänzt sie ohne die bestehenden Wagons, Käufe oder Werte zu verändern.
# Auch neue Test-Spielobjekte können diese Funktion sicher aufrufen.
function Update-SaveSchema($Game) {
    if ($null -eq $Game.PSObject.Properties['ReturnToDepot']) {
        $Game | Add-Member -NotePropertyName ReturnToDepot -NotePropertyValue $false
    }
    if ($null -eq $Game.PSObject.Properties['EnemyEventLog']) {
        $Game | Add-Member -NotePropertyName EnemyEventLog -NotePropertyValue @()
    }
    if ($null -eq $Game.PSObject.Properties['EventLog']) {
        $Game | Add-Member -NotePropertyName EventLog -NotePropertyValue @()
    }
    return $Game
}

