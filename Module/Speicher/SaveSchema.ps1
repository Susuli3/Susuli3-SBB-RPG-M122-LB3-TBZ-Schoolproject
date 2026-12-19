#requires -Version 5.1
<#
SaveSchema.ps1 - Einfaches JSON-Speichern, alte Saves und Backups. Eigenes Modul-State für Save-Pfad.
Diese Datei wird nur von Speicher.psm1 geladen. Nicht direkt starten.
#>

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

