@{
    # Jede Kategorie beschreibt ausschliesslich ihren naechsten Ausbau.
    # IC ist die Endstufe und hat darum keinen weiteren Eintrag.
    S = @{
        NextCategory = 'IR'
        Cost         = 90
        Label        = 'S -> IR'
        Result       = 'InterRegio'
        Description  = 'Mehr Prestige; bessere Zugklasse.'
        NewName      = 'InterRegio Helvetia'
        BuyMessage   = 'Zug evolviert zu InterRegio!'
    }

    IR = @{
        NextCategory = 'IC'
        Cost         = 140
        Label        = 'IR -> IC'
        Result       = 'InterCity'
        Description  = 'Höhere Zugklasse; letztes Haupt-Upgrade.'
        NewName      = 'InterCity Helvetia'
        BuyMessage   = 'Zug evolviert zu InterCity!'
    }
}
