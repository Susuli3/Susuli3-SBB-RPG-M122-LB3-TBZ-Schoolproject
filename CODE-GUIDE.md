# SBB JRPG – Code-Guide

Dieser Guide erklärt die **vorhandene Architektur von v1.5.2**, ohne die
Spiellogik zu ändern. Lernweg: erst Zugobjekte, dann Spielzustand, danach
Kampf und Konsolenanzeige.

## 1. Dateitypen und Modulgrenzen

| Dateityp | Rolle im Projekt |
|---|---|
| `*.ps1` | Launcher, Tests oder interne Funktionsdateien. |
| `*.psm1` | Ausführbarer PowerShell-Modulcode mit eigenem Scope; lädt Unterdateien und Abhängigkeiten. |
| `Modulname.psd1` | Konventionelles **Modulmanifest** direkt neben `Modulname.psm1`: Metadaten, Version, Anforderungen und Exporte. |
| `Daten/*.psd1` | **Spieldatentabelle**, keine Manifestdatei: Definitionen für Wagen, Züge, Personen-Items usw. |
| `*.json` | Veränderlicher Zustand eines gespeicherten Spielstands. |

**Dot-Sourcing** (`. <Pfad>`) lädt die Funktionen aus einer internen `.ps1`
innerhalb des jeweiligen Modul-Scope. `Import-Module` importiert ein anderes
Modul; der Router importiert dessen **Manifest**. `Export-ModuleMember` im
`.psm1` und `FunctionsToExport` im Manifest begrenzen gemeinsam die nach
aussen sichtbaren Funktionen. Beim Hinzufügen einer neuen öffentlichen
Funktion müssen in der derzeitigen Architektur **beide Exportlisten** passen.

Beispiel aus dem Zugmodul (gekürzt):

```powershell
# Module/Zug/Zug.psm1
$script:WagonTypes = Import-PowerShellDataFile -Path (
    Join-Path $PSScriptRoot 'Daten\Wagentypen.psd1'
)

. (Join-Path $PSScriptRoot 'Wagen.ps1')
. (Join-Path $PSScriptRoot 'Werte.ps1')

Export-ModuleMember -Function 'New-Wagon', 'Get-Stats'
```

Das Beispiel zeigt nur einen Teil des Moduls. Die tatsächliche Datei lädt
weitere Unterdateien und exportiert weitere Funktionen. Ein Manifest enthält
`RootModule = 'Zug.psm1'`; die eigentliche Logik steht weiter in den `.ps1`.
Die Manifest-Eigenschaft `FileList` beschreibt Dateien, **lädt sie aber nicht**.

Prüfen:

```powershell
Test-ModuleManifest .\Module\Zug\Zug.psd1
. .\SBB-JRPG-Core-Modules-Router.ps1
Get-Module Zug | Select-Object Name, Version, Path
```

## 2. Die sieben Module

| Modul | Zuständigkeit | Beispiele |
|---|---|---|
| `Zug` | Wagen, Passagiere, Werte, Entgleisung | `New-Wagon`, `Get-Stats`, `Eject-Passengers`, `Restore-Wagons` |
| `Anzeige` | UI, Ereignisse, Status und dynamische Textausrichtung | `Show-Train`, `Show-WagonGrid`, `Read-Choice` |
| `Speicher` | Neues Spiel, JSON, Autosave, Backups, Altsaves | `New-Game`, `Set-SaveFile`, `Save-Game`, `Load-Game` |
| `Strecke` | Fahrplan-API, Offline-Fallback, Formationen | `Get-Route`, `Offline-Route`, `New-Enemy` |
| `Kampf/Regeln` | Schaden, Fähigkeiten, Kampfende | `Deal-Damage`, `Inspector-Check`, `End-Battle` |
| `Kampf/Ablauf` | Eingaben, Runden, gegnerischer Zug | `Battle-Loop`, `Enemy-Turn`, `Turn-Start` |
| `Depot` | Shop, Zugentwicklung und Service | `Buy-Item`, `Repair-TrainAtDepot`, `Depot-Loop` |

`SBB-JRPG-Core-Modules-Router.ps1` ist ein **kleiner Import-Router**, kein
achträglich verstecktes Spielmodul. `Main.ps1` und `Tests.ps1` verwenden ihn,
um die Module einzubinden. Einzelne Module importieren eigene Abhängigkeiten,
sodass sie grundsätzlich unabhängig vom vollständigen Launcher ladbar sind.

## 3. Datentabellen: Definitionen statt Spielzustand

Sechs `.psd1`-Datentabellen wurden in der offiziellen v1.3 eingeführt:

| Pfad unter `Module/` | Bedeutung |
|---|---|
| `Zug/Daten/Wagentypen.psd1` | Kapazität, HP/Angriff pro Passagier, Wagenpreise |
| `Zug/Daten/Zugtypen.psd1` | Zugentwicklungen S → IR → IC und deren Kosten |
| `Zug/Daten/Personengruppen.psd1` | Schüler-/VIP-Gruppen, Mengen, Preise und Texte |
| `Strecke/Daten/OfflineStrecken.psd1` | Die drei simulierten Streckenabschnitte |
| `Strecke/Daten/Gegnerformationen.psd1` | Vorlagen für simulierte Gegnerzüge |
| `Depot/Daten/Upgrades.psd1` | Preise für Doppelstock, Compliance und Bahnhof-Joker |

Ein Beispiel aus `Wagentypen.psd1`:

```powershell
Second = @{
    Name                  = '2. Klasse'
    CapacityPerDeck       = 40
    HitPointsPerPassenger = 2.0
    AttackPerPassenger    = 0.35
    Price                 = 45
}
```

Die Werte werden in `Zug.psm1` einmal pro Modulimport mit
`Import-PowerShellDataFile` gelesen. `New-Wagon`, `Get-Stats` und das Depot
benutzen diese Definitionen für unterschiedliche Aufgaben. Die Datentabellen
sind **Vorlagen**, keine Spielstände: aktive Passagierzahlen, HP, Energie und
Upgrades werden weiterhin als Laufzeitobjekte verwaltet und als JSON gespeichert.
Für komplexe Fähigkeiten bleibt die Logik in `.ps1`, nicht in Tabellen.

## 4. Modulspezifischer Zustand statt globaler Variablen

Vor der Modulaufteilung griffen verschiedene Skripte direkt auf dieselbe
`$script:SaveFile`-Variable zu. In einem echten `.psm1` verweist `$script:`
auf **dessen eigenen Modulbereich**, nicht auf den des Launchers.

Deshalb konfiguriert der Launcher den Speicherpfad und die Streckenparameter
über exportierte Funktionen:

```powershell
Set-SaveFile 'C:\Projekte\SBB-JRPG\saves\mein-zug.json'
Save-Game $game
$geladen = Load-Game

Set-RouteEndpoints 'Zürich HB' 'Bern'
```

Bei jedem Save-Slot-Wechsel wird `Set-SaveFile` erneut aufgerufen. Auch Tests
können damit in einem separaten Testpfad arbeiten, ohne Spielerdateien zu
überschreiben.

## 5. Kampfablauf: Wer macht was?

1. `Main.ps1` startet einen Kampf über `Begin-Battle` aus **Kampf/Regeln**.
2. `Battle-Loop` aus **Kampf/Ablauf** zeichnet die Ansicht und liest die Eingabe.
3. Regel-Funktionen wie `Action-Attack` oder `Inspector-Check` berechnen die Folgen.
4. `Get-Stats` und `Eject-Passengers` aus **Zug** liefern bzw. verändern Werte.
5. `Save-Game` aus **Speicher** persistiert den Zustand nach den vorgesehenen Aktionen.
6. `Enemy-Turn` aus **Kampf/Ablauf** führt die Gegneraktion aus.
7. `End-Battle` aus **Kampf/Regeln** bestimmt Sieg bzw. Niederlage.
8. Bei Niederlage wird `ReturnToDepot` gesetzt; der Launcher öffnet das Depot.
9. `Repair-TrainAtDepot` wird erst beim manuellen Service `[8]` ausgeführt.

Regeln, Ablauf und Anzeige bleiben getrennt: Berechnungen ändern Spielobjekte;
der Ablauf bestimmt den Zeitpunkt; die Anzeige schreibt Texte. Diese Trennung
ist wichtiger als möglichst wenige Zeilen Code.

## 6. Strecken und externe Daten

Im Modul `Strecke` haben die Implementierungsdateien getrennte Aufgaben:

- `Streckenmodelle.ps1`: Objektstruktur eines Streckenabschnitts.
- `OfflineStrecken.ps1`: erstellt Offline-Objekte aus der Definitionstabelle.
- `FahrplanAPI.ps1`: API-Anfrage, Umwandlung und Offline-Fallback.
- `Zugformationen.ps1`: Formationserkennung oder simulierte Vorlagen.

Die Quellenkennzeichnung unterscheidet Live-API, manuell gewählte Offline-Daten
und API-Fallback. Live-Formationen sind experimentell. Die bestehende
Ableitung von `Occupancy` aus `journey.capacity2nd` ist nicht nachgewiesen
und sollte nicht ohne gezielte Tests als echte Auslastung verstanden werden.

## 7. Dynamische Anzeige statt statischer Leerzeichen

Seit v1.5.2 ist das Ziel ausdrücklich, das **ursprüngliche Design** zu
behalten: keine zusätzlichen Tabellenüberschriften und keine gekürzten Texte.

Die Helfer stehen in `Module/Anzeige/Raster.ps1`:

- `Format-MenuOptions`: berechnet Breiten für Taste, Artikel, Preis und Wirkung;
  mit `WidthOptions` erhalten alle Depot-Kategorien dieselben Breiten.
- `Format-WagonRows`: berechnet Breiten über **alle Wagen** eines Zuges; bei
  schmalen Fenstern verwendet es eine einheitliche mehrzeilige Darstellung.
- `Format-InlineFields`: richtet beschriftete Werte in verfügbaren Zeilen aus.
- `Show-MenuOption` bzw. `Show-MenuOptions`: zeigen Auswahlzeilen an.
- Lange Ereignismeldungen dürfen in der Darstellung umbrechen; der
  gespeicherte Meldungstext bleibt gleich.

Zug- und Wagenansichten verwenden unter anderem `Show-DepotTrainSummary` und
`Show-WagonGrid` in `Module/Anzeige/Zuganzeigen.ps1`.

## 8. Lesbarkeitsgrundsätze und historischer v1.1R-Refactor

v1.1R war ein Lesbarkeits-Refactor auf Basis von v1.1: lange Einzeiler wurden
auf mehrere Zeilen verteilt, lokale Variablen verständlicher benannt und
Kommentare den tatsächlichen Dateien zugeordnet. **Beabsichtigt war keine
Änderung der Spielregeln oder Schnittstellen.** Die offizielle v1.3 setzte
später diesen lesbaren Zweig fort.

Das zeigt sich insbesondere hier:

- **Menüs:** Jede Aktion steht in einem abgegrenzten Block.
- **Kampf:** Auswahl, gültige Aktion, Autosave und Gegenzug sind nachvollziehbar.
- **Depot:** Preisprüfung, Upgrades und Meldungen sind separat lesbar.
- **Strecken:** API-Konvertierung und Offline-Fallback sind kommentiert.
- **Speichern:** Die Rotation der drei Backups ist erklärt.
- **Zugwerte:** Passagier- und Wagenabhängigkeiten sind benannt.

Zum Lernen eignet sich diese Reihenfolge:

1. `SBB-JRPG-Core-Modules-Router.ps1`
2. `Module/Zug/Zug.psm1`, dann `Wagen.ps1` und `Werte.ps1`
3. `Module/Speicher/NeuesSpiel.ps1`
4. `Module/Kampf/Regeln/SchadenUndAktionen.ps1`
5. `Module/Kampf/Ablauf/Kampfmenue.ps1`
6. `SBB-JRPG-Main.ps1`

## 9. Funktionen gezielt prüfen und Fehler finden

```powershell
# Module einmal in die aktuelle Session laden
. .\SBB-JRPG-Core-Modules-Router.ps1

# Zugwerte isoliert ansehen
$zug = New-Train 'Testzug' 'S' @((New-Wagon 'Second'))
(Get-Stats $zug).Attack

# Speichern nur in einem Testordner ausprobieren
Set-SaveFile (Join-Path $PWD 'test.json')
$spiel = New-Game (Offline-Route)
Save-Game $spiel
Load-Game
```

Bei `CommandNotFoundException` die Importpfade und beide Exportlisten
(`Export-ModuleMember` im Modul, `FunctionsToExport` im Manifest) prüfen.
Bei falschem Save-Pfad `Set-SaveFile` überprüfen, bei falschen Streckenenden
`Set-RouteEndpoints`.

Optionaler Syntax-Check in Windows PowerShell:

```powershell
Get-ChildItem -Recurse -File |
    Where-Object { $_.Extension -in '.ps1', '.psm1' } |
    ForEach-Object {
        $tokens = $null
        $errors = $null
        [System.Management.Automation.Language.Parser]::ParseFile(
            $_.FullName, [ref]$tokens, [ref]$errors
        ) | Out-Null
        if ($errors.Count -gt 0) {
            $errors | ForEach-Object { Write-Host $_ -ForegroundColor Red }
        }
    }
```

Danach `-SelfTest`, `-Demo` und den Depot/Kampfablauf manuell prüfen.
Die statischen Checks ersetzen keinen Laufzeittest unter Windows PowerShell 5.1.
