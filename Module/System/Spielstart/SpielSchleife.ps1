#requires -Version 7.6
# Wechsel zwischen Depot, Fahrt und gespeichertem Kampf.

function Start-GameSession($Game) {
    while ($true) {
        # Ein gespeichert begonnener Kampf wird unmittelbar fortgesetzt.
        if ($null -ne $Game.Battle) {
            $battleResult = Start-BattleLoop $Game
            if ($battleResult -eq 'Q') { return }
            continue
        }
        if ($Game.ReturnToDepot) {
            $Game.ReturnToDepot = $false
            Save-Game $Game
        }

        $destination = Start-DepotLoop $Game
        switch ($destination) {
            'F' {
                $journeyResult = Start-JourneyLoop $Game
                if ($journeyResult -eq 'Q') { return }
            }
            'S' {
                $selectedPath = Select-SaveSlot
                if ($selectedPath) {
                    $Game = Open-SaveSlot $selectedPath $false
                }
            }
            'Q' { return }
        }
    }
}
