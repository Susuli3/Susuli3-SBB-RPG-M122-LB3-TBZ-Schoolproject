#requires -Version 7.6
# Das Bild wird bis zur Eingabe gesammelt. Animationen senden jedes Bild
# sofort. Beide Ausgaben verwenden dieselbe Geometrie und dieselben Farben.
function Send-JrpgFrame([string]$Kind, [string]$Prompt = '') {
    $state = $script:DisplaySession
    if ($state.Closing) { throw [OperationCanceledException]::new('Fenster geschlossen.') }
    $body = $state.Buffer.ToString()
    [void]$state.Buffer.Clear()
    if ($Kind -eq 'Eingabe') { $body = $Prompt }
    $window = if ($state.Windowed) { 'Fenster' } else { 'Vollbild' }
    $packet = @{
        Art = $Kind
        Text = $body
        Spalten = $state.Columns
        Zeilen = $state.Rows
        Fenster = $window
        # Ein einziger lokaler Takt im Fenster, keine zusätzlichen PowerShell-Bilder.
        Tempo = if ($Kind -eq 'Taste' -and (Test-ConsoleAnimation)) { [int]($script:Prefs.Speed -split ' ')[0] } else { 0 }
        Statistik = $script:Prefs.Stats -eq 'Ein'
    }
    try {
        $state.Child.StandardInput.WriteLine((ConvertTo-Json -InputObject $packet -Compress))
        $state.Child.StandardInput.Flush()
        if ($Kind -in @('Taste','Eingabe')) {
            $reply = $state.Child.StandardOutput.ReadLine()
            if ($null -eq $reply -or $reply -eq 'ENDE') {
                $state.Closing = $true
                throw [OperationCanceledException]::new('Fenster geschlossen.')
            }
            return $reply
        }
    } catch {
        if ($_.Exception -is [OperationCanceledException]) { throw }
        throw [IO.IOException]::new('Grafikausgabe unterbrochen.', $_.Exception)
    }
}

function Write-JrpgRaw([string]$Text, [switch]$Frame) {
    if ($script:DisplaySession.Active -eq 'Avalonia') {
        [void]$script:DisplaySession.Buffer.Append($Text)
        if ($Frame) { Send-JrpgFrame 'Bild' }
    } else { [Console]::Write($Text) }
}

function Read-JrpgText([string]$Prompt) {
    if ($script:DisplaySession.Active -ne 'Avalonia') { return (Read-Host $Prompt) }
    Send-JrpgFrame 'Bild'
    $answer = Send-JrpgFrame 'Eingabe' $Prompt
    if ($answer.StartsWith('TEXT ')) { return [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($answer.Substring(5))) }
    return ''
}

function Read-JrpgKey {
    if ($script:DisplaySession.Active -eq 'Avalonia') {
        $line = Send-JrpgFrame 'Taste'
        if ($line -notmatch '^KEY (\d+) (\d+)$') { throw 'Unerwartete Antwort des Grafikfensters.' }
        $mods = [int]$Matches[2]
        $key = [ConsoleKeyInfo]::new([char]0, [ConsoleKey][int]$Matches[1], [bool]($mods -band 1), [bool]($mods -band 2), [bool]($mods -band 4))
    } else { $key = [Console]::ReadKey($true) }
    if ([int]$key.Modifiers -eq 0) {
        $set = $script:Prefs.NavigationKeys
        if ($set -in @('WASD','IJKL')) {
            $index = $set.IndexOf($key.Key.ToString(), [StringComparison]::Ordinal)
            if ($index -in 0..3) {
                $mapped = @('UpArrow','LeftArrow','DownArrow','RightArrow')[$index]
                return [ConsoleKeyInfo]::new([char]0,[ConsoleKey]$mapped,$false,$false,$false)
            }
        }
    }
    return $key
}

function Update-JrpgStyle {
    $session = $script:DisplaySession
    $factor = if ($script:Prefs.Scale -eq 'Auto') { 100 } else { [int]($script:Prefs.Scale -split ' ')[0] }
    $session.Columns = [int](15600 / $factor)
    $session.Rows = [int](4400 / $factor)
    $session.BaseColumns = $session.Columns
    $session.BaseRows = $session.Rows
    $script:VisualTheme = @{} + $script:NormalTheme
    $script:WorldMapArt = $null
    switch ($script:Prefs.Theme) {
        'Nacht' {
            $script:VisualTheme.Panel = '#111A28'
            $script:VisualTheme.Linie = '#496080'
            $script:VisualTheme.Auswahl = '#C4B3FF'
            $script:VisualTheme.AuswahlHintergrund = '#393556'
        }
        'Kontrast' {
            $script:VisualTheme.Panel = '#04090F'
            $script:VisualTheme.Text = '#FFFFFF'
            $script:VisualTheme.NebenText = '#D9E9F7'
            $script:VisualTheme.Linie = '#ACC3DC'
            $script:VisualTheme.Auswahl = '#FFE858'
            $script:VisualTheme.AuswahlHintergrund = '#403915'
        }
    }
}
