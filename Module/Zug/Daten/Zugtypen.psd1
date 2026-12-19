@{
    # Jede Kategorie beschreibt ausschliesslich ihren naechsten Ausbau.
    # IC ist die Endstufe und hat darum keinen weiteren Eintrag.
    S = @{
        NextCategory = 'IR'
        Cost         = 180
        Label        = 'S -> IR'
        Result       = 'InterRegio'
        Description  = 'Bis 7 Wagen und höhere Stufen bei Traktion/Energie; regionale Karriere.'
        NewName      = 'InterRegio Helvetia'
        BuyMessage   = 'Zug evolviert zu InterRegio!'
    }

    IR = @{
        NextCategory = 'IC'
        Cost         = 360
        Label        = 'IR -> IC'
        Result       = 'InterCity'
        Description  = 'Bis 9 Wagen und zusätzliche Ausbau-Stufen.'
        NewName      = 'InterCity Helvetia'
        BuyMessage   = 'Zug evolviert zu InterCity!'
    }
}
