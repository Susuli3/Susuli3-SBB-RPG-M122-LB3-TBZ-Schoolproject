#requires -Version 7.6
# Reine Formatierung und Ausgabe von HP-Leisten.

# Show-HealthBar: Eine rein textbasierte, immer lesbare Statusleiste.
# Die Anzeige verwendet nur ASCII und benötigt weder Farben noch ANSI.
function Format-HealthBar([string]$Label, [int]$Value, [int]$Maximum) {
    $safeMaximum = [Math]::Max(1, $Maximum)
    $healthRatio = [Math]::Max(0.0, [Math]::Min(1.0, $Value / [double]$safeMaximum))
    $filledLength = [Math]::Max(0, [Math]::Min(18, [int][Math]::Round($healthRatio * 18)))
    $healthBar = ('#' * $filledLength) + ('-' * (18 - $filledLength))
    return ('    {0} [{1}] {2}/{3}' -f $Label, $healthBar, $Value, $Maximum)
}

function Show-HealthBar([string]$Label, [int]$Value, [int]$Maximum) {
    Say (Format-HealthBar $Label $Value $Maximum)
}
