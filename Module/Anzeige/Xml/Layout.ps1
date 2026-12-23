#requires -Version 7.6
# Nur bekannte Komponenten und Felder sind zugelassen. XML enthält keinen Skriptcode.
$script:UiRoot = (Get-Item (Join-Path $PSScriptRoot '../../..')).FullName
$script:Screens = @{}
$script:Grids = @{}
$layout = Read-JrpgXml (Join-Path $script:UiRoot 'Assets/Oberflaeche/Raster.xml') (Join-Path $script:UiRoot 'Assets/Oberflaeche/Schemas/Raster.xsd')
foreach ($grid in $layout.SelectNodes('/Layouts/Grid')) { $script:Grids[$grid.id] = $grid }

function Get-JrpgColumns([string]$Name, [int]$Width, [int]$Items) {
    $columns = 1
    foreach ($rule in $script:Grids[$Name].Rule) {
        if ($Width -ge [int]$rule.width -and $Items -ge [int]$rule.items) {
            $columns = [int]$rule.columns
        }
    }
    # Auch eine falsch konfigurierte Regel muss Platz für Rahmen und Fokus lassen.
    $limit = [Math]::Max(1, [int][Math]::Floor(($Width + 3) / 12))
    return [Math]::Min($Items, [Math]::Min($columns, $limit))
}

function Show-JrpgScreen {
    param([ValidateSet('Fahrten','Fahrtenbuch','Titel','Einstieg')][string]$Name, [hashtable]$Model)
    if (-not $script:Screens.ContainsKey($Name)) {
        $file = Join-Path $script:UiRoot "Assets/Oberflaeche/$Name.xml"
        $script:Screens[$Name] = (Read-JrpgXml $file (Join-Path $script:UiRoot 'Assets/Oberflaeche/Schemas/Ansicht.xsd')).DocumentElement
    }
    $screen = $script:Screens[$Name]
    foreach ($part in $screen.SelectNodes('*')) {
        if ($part.HasAttribute('when') -and -not $Model[$part.when]) { continue }
        $value = if ($part.source) { $Model[$part.source] }
        switch ($part.LocalName) {
            'Logo' {
                if ($value) {
                    $rows = Format-DetailSprite -Original $script:VisualOriginal.Umgebung.Logo -Detail $script:VisualDetail.Umgebung.Logo -Role 'Spieler' -Styled
                    foreach ($row in $rows) { Show-CenteredLine $row }
                } else { Show-CenteredLine (Format-CuiAccent 'S B B   J R P G' 'Titel') }
            }
            'Caption' { Show-CenteredLine $value }
            'TitleArt' { Show-TitleArt }
            'Heading' { Show-Section $value }
            'Markdown' { Show-JrpgMarkdownText $value }
            'Header' { Show-SceneHeader $value $screen.scene }
            'Train'  { Show-QuickTrainSummary $value }
            'Stage'  { Show-Stage $value }
            'Text'   { Write-GameMessage $value }
            'Dialog' {
                foreach ($line in (Split-DisplayText $value ((Get-DisplayWidth) - 4))) {
                    Write-GameMessage (Format-CuiPanelLine ("  " + $line) (Get-DisplayWidth) 'Auswahl')
                }
            }
            'Space' { Write-GameMessage '' }
            'Grid' {
                $options = [ordered]@{}
                foreach ($element in $part.SelectNodes('*')) {
                    if ($element.HasAttribute('when') -and -not $Model[$element.when]) { continue }
                    if ($element.LocalName -eq 'Repeat') {
                        foreach ($entry in $Model[$element.source]) {
                            $options.Add([string]$entry.Key, [string]$entry.Label)
                        }
                    } else {
                        $options.Add([string]$element.key, [string]$Model[$element.source])
                    }
                }
                $limit = Get-DisplayWidth
                if ($part.maxWidth) { $limit = [Math]::Min($limit, [int]$part.maxWidth) }
                Show-MenuGrid -Options $options -MaxWidth $limit -Centered
            }
        }
    }
}
