#requires -Version 7.6
# Spielstand auswählen, erstellen oder löschen.

function Select-SaveSlot {
    $saveDirectory = Join-Path $script:GameProjectRoot 'saves'
    if (-not (Test-Path -LiteralPath $saveDirectory)) {
        New-Item -ItemType Directory -Path $saveDirectory -Force | Out-Null
    }

    while ($true) {
        # Bei jeder Wiederholung erneut einlesen: gerade geloeschte/angelegte
        # Savefiles werden sofort sichtbar.
        $saveFiles = @(Get-ChildItem -LiteralPath $saveDirectory -Filter '*.json' -File |
            Sort-Object Name)
        Clear-ScreenSafe
        Show-Section (Get-GameText 'Hauptmenue.SpielstandWahlen')
        if ($saveFiles.Count -eq 0) {
            Write-GameMessage (Get-GameText 'Hauptmenue.NochKeineSpielstandeVorhanden')
        }
        else {
            for ($index = 0; $index -lt $saveFiles.Count; $index++) {
                Show-MenuOption ([string]($index + 1)) $saveFiles[$index].BaseName
            }
        }
        Write-GameMessage ''
        Show-MenuOption 'N' (Get-GameText 'Hauptmenue.NeuenSpielstandErstellen')
        Show-MenuOption 'D' (Get-GameText 'Hauptmenue.SpielstandLoschenMitBestatigung')
        Show-MenuOption '0' (Get-GameText 'Hauptmenue.ZuruckZumHauptmenu')
        Write-GameMessage ''
        $choice = Read-Choice (Get-GameText 'Hauptmenue.Spielstand')

        if ($choice -eq '0' -or $choice -eq 'Q') { return $null }
        if ($choice -eq 'N') {
            $saveName = Read-Host (Get-GameText 'Hauptmenue.NameDesNeuenSpielstandes')
            $cleanName = ([string]$saveName -replace '[^a-zA-Z0-9äöüÄÖÜ _\-]', '').Trim()
            if ([string]::IsNullOrWhiteSpace($cleanName)) {
                Write-GameMessage (Get-GameText 'Hauptmenue.DerNameDarfNichtLeerSein')
                Wait-GameConfirmation
                continue
            }
            $newPath = Join-Path $saveDirectory ($cleanName + '.json')
            if (Test-Path -LiteralPath $newPath) {
                Write-GameMessage (Get-GameText 'Hauptmenue.EinSpielstandMitDiesemNamenExistiertBereits')
                Wait-GameConfirmation
                continue
            }
            return $newPath
        }
        if ($choice -eq 'D') {
            if ($saveFiles.Count -eq 0) { continue }
            $deleteOptions = [ordered]@{}
            for ($fileIndex = 0; $fileIndex -lt $saveFiles.Count; $fileIndex++) { $deleteOptions[[string]($fileIndex + 1)] = $saveFiles[$fileIndex].BaseName }
            $deleteOptions['0'] = 'Zurück'
            $selectedNumber = Read-MenuSelection -Options $deleteOptions -Prompt 'Spielstand zum Löschen wählen'
            $index = ConvertTo-SelectionIndex -Text $selectedNumber -Count $saveFiles.Count
            if ($index -lt 0 -or $index -ge $saveFiles.Count) { continue }
            $selectedSaveFile = $saveFiles[$index]
            Write-GameMessage ((Get-GameText 'Hauptmenue.Ausgewahlt') + $selectedSaveFile.Name)
            if (-not (Read-SafeConfirmation (Get-GameText 'Hauptmenue.EndgultigLoschenJaNein'))) { continue }

            Remove-Item -LiteralPath $selectedSaveFile.FullName -Force
            $backupDirectory = Join-Path $saveDirectory 'backups'
            if (Test-Path -LiteralPath $backupDirectory) {
                Get-ChildItem -LiteralPath $backupDirectory -File |
                    Where-Object { $_.Name -match ('^' + [regex]::Escape($selectedSaveFile.BaseName) + '\.backup[123]\.json$') } |
                    Remove-Item -Force
            }
            continue
        }
        $index = ConvertTo-SelectionIndex -Text $choice -Count $saveFiles.Count
        if ($index -ge 0) { return $saveFiles[$index].FullName }
    }
}
