#requires -Version 7.6
# Lesbare Kapiteldateien: erste Zeile ist der Titel, danach folgt Markdown.
# Texte sind Daten; die Kapitel werden gelesen, ohne sie als PowerShell auszuführen.
function Import-JrpgMarkdownDocument([string]$LiteralPath) {
    $documentText = (Get-Content -LiteralPath $LiteralPath -Raw -Encoding utf8 -ErrorAction Stop).Replace("`r`n", "`n")
    $documentLines = $documentText -split "`n", 2
    if ($documentLines[0] -notmatch '^#\s+(\S.*)$') {
        throw "Markdown-Titel fehlt: $LiteralPath"
    }
    $documentTitle = $Matches[1].Trim()
    $documentBody = if ($documentLines.Count -gt 1) { $documentLines[1].Trim() } else { '' }
    $paragraphs = if ($documentBody.Length -gt 0) { $documentBody -split '\n[ \t]*\n(?:[ \t]*\n)*' }
    return [ordered]@{
        Titel = $documentTitle
        Abschnitte = @($paragraphs | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
        Markdown = $documentBody
    }
}
