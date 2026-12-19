#requires -Version 7.6
# Native Markdown-Ausgabe nur bei ANSI-fähigen interaktiven Hosts.
# Die Textversion bleibt in Tests und umgeleiteten Terminals lesbar.
function Show-JrpgMarkdownText([string]$Markdown) {
    if ([string]::IsNullOrWhiteSpace($Markdown)) { return }
    if (Test-CuiAnsiSupport) {
        try {
            $renderedMarkdown = ConvertFrom-Markdown -InputObject $Markdown -AsVT100EncodedString -ErrorAction Stop
            if (-not [string]::IsNullOrWhiteSpace($renderedMarkdown.VT100EncodedString)) {
                Say $renderedMarkdown.VT100EncodedString
                return
            }
        }
        catch { } # Optionales Styling darf das Spiel nicht unterbrechen.
    }
    $availableWidth = [Math]::Max(10, (Get-DisplayWidth) - 4)
    foreach ($markdownLine in ($Markdown -split '\r?\n')) {
        if ([string]::IsNullOrWhiteSpace($markdownLine)) { Say ''; continue }
        foreach ($displayLine in @(Split-DisplayText -Text $markdownLine -Width $availableWidth)) {
            Say ('    ' + $displayLine)
        }
    }
    Say ''
}
