#requires -Version 7.6
<#
Regressionstests der 7.6-Migration: Laufzeit, Datenformat, Kompatibilitaet.
Automatisch von -SelfTest aufgerufen. Keine Internetverbindung erforderlich.
#>
function Run-PowerShell76Tests {
    Show-Subsection 'POWERSHELL 7.6 / JSON-MIGRATION'
    Assert-True ($PSVersionTable.PSVersion -ge [version]'7.6') 'PowerShell >= 7.6 vorhanden'
    Assert-True ($PSVersionTable.PSEdition -eq 'Core') 'Moderne Core-Edition aktiv'

    $projectRoot = Split-Path -Parent $PSScriptRoot
    $entryScripts = @(Get-ChildItem -LiteralPath $projectRoot -File -Filter '*.ps1')
    Assert-True (($entryScripts.Count -eq 2) -and
        ('SBB-JRPG-Main.ps1' -in $entryScripts.Name) -and
        ('SBB-JRPG-Tests.ps1' -in $entryScripts.Name)) `
        'Nur Main und Tests sind PowerShell-Einstiege im Projektordner'
    foreach ($helper in @('PowerShellStart.ps1', 'Initialisierung.ps1')) {
        Assert-True (Test-Path -LiteralPath (Join-Path $projectRoot ('Module/System/' + $helper)) -PathType Leaf) `
            ('Interne Startdatei vorhanden: ' + $helper)
    }
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $projectRoot 'Start-SBB-JRPG.cmd'))) `
        'Kein separater CMD-Starter erforderlich'

    $definitions = @(
        'Zug/Daten/Wagentypen.json'
        'Zug/Daten/Zugtypen.json'
        'Zug/Daten/Personengruppen.json'
        'Depot/Daten/Upgrades.json'
    )
    foreach ($relative in $definitions) {
        $path = Join-Path (Join-Path $PSScriptRoot '..') ('Module/' + $relative)
        $schema = [System.IO.Path]::ChangeExtension($path, '.schema.json')
        $text = Get-Content -LiteralPath $path -Raw -Encoding utf8
        Assert-True (Test-Json -Json $text -SchemaFile $schema -ErrorAction Stop) `
            ('JSON-Schema: ' + $relative)
    }
    $wrongWagon = '{"Second":{"Name":"Test","Price":"unbekannt"}}'
    $wagonSchema = Join-Path $PSScriptRoot '../Module/Zug/Daten/Wagentypen.schema.json'
    $invalidWasRejected = $false
    try {
        $invalidWasRejected = -not (Test-Json -Json $wrongWagon -SchemaFile $wagonSchema -ErrorAction Stop)
    }
    catch {
        $invalidWasRejected = $true
    }
    Assert-True $invalidWasRejected 'Schema lehnt ungueltigen Datentyp ab'

    Assert-True ((Get-WagonDefinition 'Second').Price -eq 45) '2.-Klasse-Preis unveraendert'
    Assert-True ((Get-WagonDefinition 'First').CapacityPerDeck -eq 24) '1.-Klasse-Kapazitaet unveraendert'
    Assert-True ((Get-PassengerItemDefinition 'V').Passengers -eq 4) 'Alte VIP-Saves bleiben lesbar'

    $dateSample = ConvertFrom-Json -InputObject '{"OperationDate":"2026-12-07T12:00:00Z"}' -DateKind String
    Assert-True ($dateSample.OperationDate -is [string]) `
        'Alte JSON-Datumsangaben bleiben unveraenderte Strings'

    $sample = New-Game (Get-OfflineRoute)
    Assert-True ($sample.Version -eq 1) 'JSON-Save-Schema bleibt Version 1'
    Assert-True ([bool](Get-Command Format-HealthBar -ErrorAction SilentlyContinue)) `
        'Textbasierte Healthbars bleiben als CUI-Fallback erhalten'
}
