#requires -Version 7.6
# Beim Laden werden nur die erlaubten Zustände und Übergänge übernommen.
$bookRoot = Join-Path $PSScriptRoot '../Daten'
$letterDocument = Read-JrpgXml (Join-Path $bookRoot 'Fahrtenbuch.xml') (Join-Path $bookRoot 'Fahrtenbuch.xsd')
$machine = Read-JrpgXml (Join-Path $bookRoot 'Fahrtenbuch.scxml')
$ns = [System.Xml.XmlNamespaceManager]::new($machine.NameTable)
$ns.AddNamespace('s','http://www.w3.org/2005/07/scxml')
$script:FirstLetter = $machine.DocumentElement.initial
$script:MailCatalog = [ordered]@{}
foreach ($letter in $letterDocument.SelectNodes('/Fahrtenbuch/Auftrag')) {
    $script:MailCatalog.Add([string]$letter.id, $letter)
}
$script:Transitions = @{}
foreach ($state in $machine.SelectNodes('/s:scxml/s:state', $ns)) {
    $links = $state.SelectNodes('s:transition', $ns)
    if ($links.Count -ne 1 -or -not $script:MailCatalog.Contains($state.id) -or
        $links[0].event -ne $script:MailCatalog[$state.id].ereignis) {
        throw "Unklarer Übergang im Fahrtenbuch bei $($state.id)"
    }
    $script:Transitions.Add($state.id, $links[0].target)
}
$final = $machine.SelectSingleNode('/s:scxml/s:final', $ns)
$cursorId = $script:FirstLetter
foreach ($id in $script:MailCatalog.Keys) {
    if ($id -ne $cursorId) { throw "Reihenfolge im Fahrtenbuch bei $id prüfen." }
    $cursorId = $script:Transitions[$id]
}
if (-not $final.id -or $cursorId -ne $final.id) { throw 'Endzustand fehlt.' }

function Get-JourneyLetters($Game) {
    $current = $Game.JournalState ?? $script:FirstLetter
    $locked = $false
    foreach ($letter in $script:MailCatalog.Values) {
        $active = $letter.id -eq $current
        $done = -not $locked -and -not $active
        $status = if ($active) { 'Aktiv' } elseif ($locked) { 'Versiegelt' } else { 'Zugestellt' }
        [pscustomobject]@{
            Key = $letter.id
            Label = "$status · $($letter.titel) · CHF $($letter.chf)"
            Active = $active
            Text = if ($done) { $letter.Antwort } elseif ($active) { $letter.Brief } else { 'Zuerst den vorherigen Brief zustellen.' }
        }
        if ($active) { $locked = $true }
    }
}

# Nur bei einer abgeschlossenen Fahrt aufrufen. Der reguläre Autosave
# sichert Geld und Folgeauftrag gemeinsam mit der Kampfbelohnung.
function Complete-JourneyLetter($Game) {
    $id = $Game.JournalState ?? $script:FirstLetter
    $letter = $script:MailCatalog[$id]
    if (-not $letter -or $Game.CurrentStation -ne $letter.ziel) { return }
    $Game | Add-Member -NotePropertyName JournalState -NotePropertyValue $script:Transitions[$id] -Force
    $Game.Player.Money = [int]$Game.Player.Money + [int]$letter.chf
    return "Fahrtenbuch · $($letter.titel) · +CHF $($letter.chf) · $($letter.Antwort)"
}
