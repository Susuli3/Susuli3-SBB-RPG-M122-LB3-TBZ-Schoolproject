#requires -Version 7.6
# Kapitel werden bewusst schmaler als der Spielbildschirm gesetzt.
# Überschriften, Listen und Absätze behalten ihre Struktur, auch ohne ANSI.
function Format-JrpgMarkdownLines([string]$Markdown) {
    if ([string]::IsNullOrWhiteSpace($Markdown)) { return }
    $availableWidth = [Math]::Max(10,[Math]::Min(96,(Get-DisplayWidth) - 4))
    $indent = ' ' * [Math]::Max(0,[int][Math]::Floor(((Get-DisplayWidth) - $availableWidth) / 2))
    foreach ($markdownLine in ($Markdown -split '\r?\n')) {
        if ([string]::IsNullOrWhiteSpace($markdownLine)) { ''; continue }
        if ($markdownLine -match '^#{1,6}\s+(.+)$') {
            foreach ($headingLine in @(Split-DisplayText -Text $Matches[1] -Width $availableWidth)) {
                ($indent + (Format-CuiAccent $headingLine 'Auswahl'))
            }
            continue
        }
        $lineText = $markdownLine.Replace('**','').Replace('`','')
        $listPrefix = ''
        if ($lineText -match '^\s*[-*]\s+(.+)$') { $lineText = $Matches[1]; $listPrefix = '▪ ' }
        elseif ($lineText -match '^\s*(\d+\.)\s+(.+)$') { $listPrefix = $Matches[1] + ' '; $lineText = $Matches[2] }
        $wrapped = @(Split-DisplayText -Text $lineText -Width ([Math]::Max(1,$availableWidth - $listPrefix.Length)))
        for ($lineIndex = 0; $lineIndex -lt $wrapped.Count; $lineIndex++) {
            $prefix = if ($lineIndex -eq 0) { Format-CuiAccent $listPrefix 'Auswahl' } else { ' ' * $listPrefix.Length }
            ($indent + $prefix + $wrapped[$lineIndex])
        }
    }
    ''
}

function Show-JrpgMarkdownText([string]$Markdown) {
    foreach ($line in @(Format-JrpgMarkdownLines $Markdown)) { Write-GameMessage $line }
}
