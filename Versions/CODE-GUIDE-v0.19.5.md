# Aktuelle Konventionen ab v0.19

Die folgende Ergänzung hat Vorrang vor historischen Abschnitten. Verwende genehmigte PowerShell-Verben, sprechende Variablennamen, klare Parameter und eine eindeutige Rückgabe. Neue zustandsändernde Befehle sollen ihre Eingaben prüfen, nicht die Konsole steuern und keine unbeabsichtigten Pipeline-Ausgaben erzeugen. Der Controller speichert erfolgreiche Aktionen vor Animation und Anzeige. Keine Hintergrund- oder UI-Funktion darf Spiellogik wiederholen.

Die Kampfphasen und das Resultatobjekt sind in [Versions/v0.19-Code-Professionalisierung.md](Versions/v0.19-Code-Professionalisierung.md) beschrieben. Benutze `ConvertTo-SelectionIndex` für nummerierte Eingaben. Die alten öffentlichen Namen bleiben als Aliase erreichbar; neuen Code mit den neuen Namen schreiben. Format: PS1/PSM1 = Logik, PSD1 = Modulmanifest, JSON = Daten, Markdown = Bücher, TXT = Pixel-Sprites. UTF-8 mit genau einem BOM für alle PowerShell-Dateien.

---

# SBB JRPG – Code-Guide

Dieser Guide beschreibt die Architektur mit historischen Abschnitten ab v0.10.
Für die aktuelle Struktur gilt v0.15; ältere Abschnitte sind historische Referenz. Lernweg: erst Zugobjekte, dann Spielzustand, danach
Kampf und Konsolenanzeige.

## v0.15: Inhalte und Konventionen

| Bearbeitung | Ort |
|---|---|
| Buch oder Kapitel schreiben | `Handbuch/<Buch>/<Kapitel>/` (Markdown) |
| Handbuchpfade und Reihenfolge | `Handbuch/Struktur.json` |
| Handbuch-Navigationstexte | `Handbuch/Navigation.json` |
| Spieltexte | `Sprache/de-CH/` (sieben Dateien, alte Schlüssel) |
| Tutorial-Schritte | `Module/Depot/Daten/Einstieg.json` (Textschlüssel) |
| Statische Shop-Optionen | `Module/Depot/Daten/Shop.json` (Tasten und IDs) |
| Wirtschaft, Offline-Strecken, Gegnerformationen | Jeweils `Daten/*.json` mit Schema im eigenen Modul |

Markdown: Erste Zeile `# Titel`, danach Leerzeile und Inhalt. Die CUI nutzt
`ConvertFrom-Markdown -AsVT100EncodedString` nur bei ANSI-Unterstützung;
ansonsten wird lesbarer, umgebrochener Quelltext ausgegeben. Kapitel-IDs bleiben
unabhängig vom Titel stabil. Mehrfach referenzierte Kapitel werden nur einmal gespeichert.
Der Root-Pfad zeigt nur [0], in Unterknoten bleibt [Q] sichtbar.

Die JSON-Schemas der Sprache werden durch native Tests geprüft, die statischen
Spieldaten und die Handbuchstruktur beim Laden. Daten werden nicht ausgeführt.
Keine separate Engine für dynamische Menüs: Zustandswechsel bleiben in PowerShell.
Bestehende Abkürzungen im öffentlichen Datenmodell bleiben unverändert.

## v0.14: Struktur und Konventionen (Basis, Handbuchpfade oben aktualisiert)

**Öffentliche Einstiege:** `SBB-JRPG-Main.ps1` und `SBB-JRPG-Tests.ps1`.
Beide wechseln bei Bedarf von Windows PowerShell 5.1 zu PS 7.6 und laden
anschliessend die unveränderten acht öffentlichen Modulgrenzen.

| Bereich | Dateien und Verantwortung |
|---|---|
| Spielstart | `Module/System/Spielstart/`: SpielstandAuswahl, SpielstandStart, Einstellungen, FahrtenMenue, SpielSchleife. Gemeinsamer Script-Scope des Main-Einstiegs. |
| Anzeige | `Konsole.ps1` für Eingabe/Ausgabe; `Konsole/` für TerminalStil, Gesundheitsanzeige und Animationen; `Raster.ps1` / `WagenRaster.ps1` für Layout; `Zuganzeigen.ps1` / `Streckenanzeigen.ps1` für Ansichten. |
| Handbuch | `Module/Anzeige/Handbuch/`: HandbuchDaten.ps1 für Laden/Validieren, HandbuchNavigation.ps1 für Pfade, Handbuch.ps1 für CUI. Inhalte im Root-Ordner `Handbuch/`. |
| Depot | DepotHub.ps1 als Hub; `Ansichten/` für Builder, Service, Einführung und Informationen; `Shop/` für Kategorien, Käufe, Markt und Verträge. DepotService.ps1 enthält Service-Regeln. |
| Kampf | Kampfmenue.ps1 bleibt der aktive Ablauf; Kampfergebnis.ps1 enthält die Abschlussansicht. Regeln bleiben im Regeln-Modul. |
| Speicher | Speicherdateien.ps1 verwaltet den Pfad; Sicherungen.ps1 die Rotation; SpielstandLesen.ps1 und SpielstandSchreiben.ps1 den Dateizugriff. SaveSchema.ps1 bleibt die Migration. |
| Wirtschaft | Auftraege.ps1 für Verträge, Regionen.ps1 für Freischaltungen; Markt und Kampfabrechnung bleiben getrennt. |
| Tests | Tests/TestHilfen.ps1 für Assertions, Selbsttest.ps1 für Suite, Demo.ps1 für Demonstration, Projektstruktur.ps1 für Parser-/Manifestprüfungen. |

### Lesbarkeit vor Kürze

- Eine Datei pro zusammenhängender Verantwortung, nicht pro einzelner Funktion.
- Bestehende öffentliche Funktions- und Parameternamen sowie persistente IDs
  bleiben kompatibel. Neue lokale Variablen beschreiben ihren Zweck, z. B.
  `childIdentifier`, `candidateSavePath`, `storedWagonIndex`.
- Keine unnötigen Ein-Buchstaben-Variablen, keine unnötige Pipeline-Verdichtung.
  Domänenbegriffe wie HP und XP bleiben im öffentlichen Datenmodell bestehen.
- Interne `.ps1`-Dateien teilen den Scope ihres Moduls. Neue `.psm1`-Module
  sind nur bei eigenständiger Verantwortung und klarer Schnittstelle sinnvoll.
- Manifest `FunctionsToExport` bleibt die öffentliche Schnittstelle; `FileList`
  dokumentiert die vorhandenen Dateien. Daten und UI-Texte werden nicht als Code ausgeführt.
- JSON-Saveformat bleibt Version 1. Keine Umbenennung gespeicherter Eigenschaften.
- CUI und Demo dürfen nicht mit neuen Spielfunktionen vermischt werden.

## v0.12.2: Startstruktur

- `SBB-JRPG-Main.ps1`: öffentlicher Spieleinstieg.
- `SBB-JRPG-Tests.ps1`: öffentlicher Test- und Demo-Einstieg.
- `Module/System/PowerShellStart.ps1`: interner Laufzeitwechsel, in PS5.1 parsbar.
- `Module/System/Initialisierung.ps1`: UTF-8 und Import der acht Spielmodule;
  erst in PowerShell 7.6+ laden. Kein eigenes Modulmanifest erforderlich.
- Die vier statischen JSON-Tabellen seit v0.12 bleiben unverändert. Ältere
  PSD1-Beispiele weiter unten dokumentieren historische Versionen.

## v0.10: Verantwortlichkeiten für die neuen Systeme

| Datei | Verantwortung |
|---|---|
| `Module/Wirtschaft/Wirtschaft.psd1` | Richtiges Modulmanifest; exportiert öffentliche Wirtschaftsfunktionen. |
| `Module/Wirtschaft/Daten/Wirtschaft.psd1` | Reine Datentabelle für Prozentsätze, Grundpreise und Drop-Raten. |
| `Module/Wirtschaft/Logik/Markt.ps1` | Demand, Bestand, Preise, Rückkauf, Cooling Items. |
| `Module/Wirtschaft/Logik/Auftraege.ps1` | Lieferantenverträge, Reputation-Voraussetzungen und Region-Sperren. |
| `Module/Wirtschaft/Logik/Kampfabrechnung.ps1` | Leistungssnapshot und Sieg-/Niederlagen-Bewertung. |
| `Module/Kampf/Regeln/Wagenfaehigkeiten.ps1` | Voraussetzungen und Zustandsänderungen der Klassenfähigkeiten. |
| `Module/Kampf/Regeln/Billetkontrolle.ps1` | Eine Kontrolle je Streckenabschnitt; Auswurf und Geldbusse. |
| `Module/Zug/Passagiere.ps1` | Fahrgasttransfer und zufällige/persistente ungültige Tickets. |
| `Module/Depot/DepotMenue.ps1` | Anzeige und Auslösen von Shopkäufen; Preisberechnung kommt aus Wirtschaft. |
| `Module/Speicher/SaveSchema.ps1` | Ergänzt ältere Saves ohne Verlust von Wagen, HP und Fortschritt. |

**Abhängigkeiten:** `Zug` ist Basismodul. `Wirtschaft` importiert `Zug`;
`Speicher`, `Depot` und `Kampf/Regeln` importieren `Wirtschaft`.
`Kampf/Ablauf` kennt die Regeln, führt aber keine eigenen Preisformeln aus.
Der Haupt-Router importiert alle acht Modulmanifeste; es existiert weiterhin
**kein** separates CUI-Modul.

**Daten vs. Zustand:** Basiswerte stehen in `.psd1`, aktuelle Nachfrage,
Verträge, Buffs, permanente Tickets und Kampfsnapshots in JSON. Kein
Komponente liest zur Laufzeit ihren Zustand direkt aus einer fremden
Implementierungsdatei.

### Wichtige Abläufe

```text
Kauf: Shop-Loop -> Get-ShopPrice -> Buy-Item -> Complete-MarketPurchase -> Save-Game
Kampf: Battle-Loop -> Wagenfähigkeit/Kontrolle/Angriff -> Enemy-Turn
      -> Advance-JourneyTurn -> Save-Game
Ende: End-Battle -> Get-BattleSettlement -> Apply-BattleSettlement
      -> Update-SupplierContract -> Complete-BattleMarketCycle -> Save-Game
```

Die Abrechnung wird genau einmal vergeben, weil `End-Battle` nach der
Abrechnung das gespeicherte `Battle`-Objekt entfernt.

**Migration:** Die aktuellen Module halten weiterhin das alte
`Version = 1`-Saveformat kompatibel; fehlende Felder werden ergänzt.
Alte Schüler-/VIP-Verbrauchsgegenstände werden einmalig vergütet.

---

## Seit v0.7: So haengen Depot, Builder und Wagen-HP zusammen

1. **`SBB-JRPG-Main.ps1`**: Titelbildschirm, Save-Auswahl und Fahrtenmenü.
   Die Spielschleife startet nach der Save-Wahl im Depot.
2. **`Module/Depot/DepotHub.ps1`**: `Depot-Loop`, `Builder-Loop` und
   `Service-Loop`. Untermenüs geben an den Depot-Hub zurück.
3. **`Module/Depot/DepotMenue.ps1`**: `Shop-Loop`; Käufe legen Wagen
   in `Train.OwnedWagons`, nicht direkt in `Train.Wagons`.
4. **`Module/Zug/Wagen.ps1`**: `Store-Wagon`, `Equip-OwnedWagon` und
   `Move-Wagon`. Reihenfolge ist die Schadensreihenfolge.
5. **`Module/Zug/Gesundheit.ps1`**: Wagen-HP, normaler Schaden,
   Heilung und Synchronisation des gesamten Zug-HP-Werts.
6. **`Module/Speicher/SaveSchema.ps1`**: ergänzt fehlende Felder aus älteren Versionen.
   Alte Zug-HP-Werte werden proportional übertragen.
7. **`Tests/BuilderUndGesundheit.ps1`**: testet diese neuen Regeln ohne Menüs.

**Wichtig:** `Train.HP` ist weiterhin im JSON vorhanden. Er wird nun aus
`Wagon.HP` abgeleitet. Die Spieldaten sind nicht in der Oberfläche gespeichert;
Builder, Kampf und Service benutzen dieselben Zugobjekte.

### Schadensablauf

```text
Deal-Damage → Add-WagonDamage → ggf. Entgleisung → Sync-TrainHealth
                                          ↓
                                        Get-Stats
```

`Deal-Damage` behält Schutz und Überfüllungs-Malus. Danach werden HP
von vorne nach hinten einzelnen aktiven Wagen abgezogen. Erst bei
Entgleisung verliert ein Wagen seinen Beitrag zu Angriff, Kapazität und
Restaurant-Effekten. Essen und gegnerische Restaurantheilung verwenden
`Add-WagonHealing` und heilen keine bereits entgleisten Wagen.

Die Station stellt einen Wagen nach den bisherigen zwei getrennten Aktionen
mit 50% seiner maximalen Wagen-HP wieder her. Der Depot-Service kann Wagen
jederzeit vollständig reparieren. Beide Oberflächen sind hier noch die
vorhandene CUI; eine spätere WPF-Schicht kann dieselben Funktionen aufrufen.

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
Modul; der Router importiert dessen **Manifest**. `FunctionsToExport` im jeweiligen Manifest ist ab v0.6 die **einzige
Liste der oeffentlichen Funktionen**. Interne Hilfsfunktionen koennen von
Dateien desselben Moduls weiterhin aufgerufen werden. Die `.psm1`-Datei
muss ihre Exporte nicht noch einmal wiederholen.

Beispiel aus dem Zugmodul (gekürzt):

```powershell
# Module/Zug/Zug.psm1
$script:WagonTypes = Import-PowerShellDataFile -Path (
    Join-Path $PSScriptRoot 'Daten\Wagentypen.psd1'
)

. (Join-Path $PSScriptRoot 'Wagen.ps1')
. (Join-Path $PSScriptRoot 'Werte.ps1')

# Die oeffentlichen Funktionen stehen in Zug.psd1 unter FunctionsToExport.
```

Das Beispiel zeigt nur einen Teil des Moduls. Die tatsaechliche Datei laedt
weitere Unterdateien. Die Exporte bestimmt das Manifest. Ein Manifest enthält
`RootModule = 'Zug.psm1'`; die eigentliche Logik steht weiter in den `.ps1`.
Die Manifest-Eigenschaft `FileList` beschreibt Dateien, **lädt sie aber nicht**.

Prüfen:

```powershell
Test-ModuleManifest .\Module\Zug\Zug.psd1
. .\Module/System/Initialisierung.ps1
Get-Module Zug | Select-Object Name, Version, Path
```

## 2. Die Spielmodule

| Modul | Zuständigkeit | Beispiele |
|---|---|---|
| `Zug` | Wagen, Passagiere, Werte, Entgleisung | `New-Wagon`, `Get-Stats`, `Eject-Passengers`, `Restore-Wagons` |
| `Anzeige` | UI, Ereignisse, Status und dynamische Textausrichtung | `Show-Train`, `Show-WagonGrid`, `Read-Choice` |
| `Wirtschaft` | Markt, Verträge, Kampfbelohnungen | siehe Modulmanifest für Exporte |
| `Speicher` | Neues Spiel, JSON, Autosave, Backups, Altsaves | `New-Game`, `Set-SaveFile`, `Save-Game`, `Load-Game` |
| `Strecke` | Fahrplan-API, Offline-Fallback, Formationen | `Get-Route`, `Offline-Route`, `New-Enemy` |
| `Kampf/Regeln` | Schaden, Fähigkeiten, Kampfende | `Deal-Damage`, `Inspector-Check`, `End-Battle` |
| `Kampf/Ablauf` | Eingaben, Runden, gegnerischer Zug | `Battle-Loop`, `Enemy-Turn`, `Turn-Start` |
| `Depot` | Shop, Zugentwicklung und Service | `Buy-Item`, `Repair-TrainAtDepot`, `Depot-Loop` |

`Module/System/Initialisierung.ps1` ist ein **Initialisierungsskript mit UTF-8-Konfiguration und Import-Router**, kein
achträglich verstecktes Spielmodul. `Main.ps1` und `Tests.ps1` verwenden ihn,
um die Module einzubinden. Einzelne Module importieren eigene Abhängigkeiten,
sodass sie grundsätzlich unabhängig vom vollständigen Launcher ladbar sind.

## 3. Datentabellen: Definitionen statt Spielzustand

Sechs `.psd1`-Datentabellen wurden in der offiziellen v0.3 eingeführt:

| Pfad unter `Module/` | Bedeutung |
|---|---|
| `Zug/Daten/Wagentypen.psd1` | Kapazität, HP/Angriff pro Passagier, Wagenpreise |
| `Zug/Daten/Zugtypen.psd1` | Zugentwicklungen S → IR → IC und deren Kosten |
| `Zug/Daten/Personengruppen.psd1` | Historische Schüler-/VIP-Gruppen für v0.9-Kompatibilität (in v0.10 keine Shop-Artikel) |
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

### Ergänzungen aus v0.6

- Wagen-Namen, Shop-Beschreibungen und Wagen-Effekttexte lesen gemeinsam
  die jeweiligen `.psd1`-Definitionen; der Depot-Text wird nicht dupliziert.
- Der maximale Compliance-Level steht in `Depot/Daten/Upgrades.psd1`.
- Bahnhof-Reparatur nutzt seit v0.7 `Get-WagonMaximumHP` und stellt
  einen Wagen nach zwei getrennten Aktionen mit halben HP wieder her.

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

1. `Main.ps1` startet aus dem Depot über das Fahrtenmenü einen Kampf
   mit `Begin-Battle` aus **Kampf/Regeln**.
2. `Battle-Loop` aus **Kampf/Ablauf** zeichnet die Ansicht und liest die Eingabe.
3. Regel-Funktionen wie `Action-Attack` oder `Inspector-Check` berechnen die Folgen.
4. `Get-Stats` und `Eject-Passengers` aus **Zug** liefern bzw. verändern Werte.
5. `Save-Game` aus **Speicher** persistiert den Zustand nach den vorgesehenen Aktionen.
6. `Enemy-Turn` aus **Kampf/Ablauf** führt die Gegneraktion aus.
7. `End-Battle` aus **Kampf/Regeln** bestimmt Sieg bzw. Niederlage.
8. Bei Niederlage wird `ReturnToDepot` gesetzt; der Launcher öffnet das Depot.
9. `Repair-TrainAtDepot` wird erst bei Auswahl von Depot → Service →
   Komplettservice ausgeführt. Weitere Servicefunktionen reparieren nur
   Wagen, füllen Passagiere oder Energie separat auf.

Regeln, Ablauf und Anzeige bleiben getrennt: Berechnungen ändern Spielobjekte;
der Ablauf bestimmt den Zeitpunkt; die Anzeige schreibt Texte. Diese Trennung
ist wichtiger als möglichst wenige Zeilen Code.

### Strukturierte Aktionen (v0.6)

Vorher erkannte das Kampfmenue den Erfolg einer Bahnhof- oder
Personengruppen-Aktion durch Pruefung ihrer deutschen Meldung. Das war
fehleranfaellig: Schon das Umformulieren eines Satzes konnte veraendern,
ob der Gegner einen Zug bekam.

Jetzt gibt es zwei neue Funktionen:

```powershell
$ergebnis = Invoke-StationAction $game 'E'
# $ergebnis.Success
# $ergebnis.ConsumesTurn
# $ergebnis.Message

$ergebnis = Invoke-PassengerItemAction $game.Player 'S'
```

`Battle-Loop` prueft `ConsumesTurn` statt einen Textanfang wie `Bahnhof:`.
Die aelteren `Use-Station` und `Use-PassengerItem` geben weiterhin die
bisherigen Textmeldungen zurueck. Dadurch bleiben alte Aufrufer kompatibel.

### Sichere Speicherung (v0.6)

1. `Save-Game` erzeugt den JSON-Text mit der bisherigen Tiefe 24.
2. Es prueft die notwendigen Spielstrukturen (Version 1, Spieler, Wagen,
   Route, Etappen und wichtige Werte).
3. Es schreibt eine temporaere Datei im Zielordner und liest sie zur Probe.
4. Ist das vorherige Hauptfile gueltig, wird es in die drei Backups rotiert.
   Ein bereits beschaedigtes Hauptfile ueberschreibt kein gesundes Backup.
5. Die temporaere Datei ersetzt den Spielstand mittels
   `[System.IO.File]::Replace`; bei einer Erstspeicherung wird sie verschoben.
6. In Windows PowerShell 5.1 erhaelt `File.Replace` einen echten temporaeren
   Backup-Pfad statt `$null`. Die kurzlebige Datei wird nach dem Austausch
   entfernt. Die drei normalen Backups bleiben davon unabhaengig bestehen.

`Load-Game` liest erst den Hauptspielstand und versucht bei einem Problem
backup1 bis backup3. Das wiederhergestellte Spiel wird erst beim naechsten
normalen Speichern zur Hauptdatei. Der Save-Pfad und das JSON-Schema bleiben
unveraendert.

### Automatische Tests

`SBB-JRPG-Tests.ps1 -SelfTest` fuehrt weiterhin die bisherigen Mechanik-
und Layout-Tests aus. Zusaetzlich laedt es `Tests/Regression.ps1` und prueft:

- PowerShell-Syntax aller Skripte/Manifeste/Datentabellen.
- Erfolg und Zugverbrauch von Bahnhof- und Personengruppen-Aktionen.
- Bisherige Text-Schnittstellen und Modul-Sichtbarkeit.
- Save/Load, wiederholtes Speichern desselben Slots und Etappenfortschritt.
- Alle drei Backup-Generationen, kaputte JSON-Dateien und Backup-Recovery.
- Entfernen temporaerer Dateien nach erfolgreicher Ersetzung.
- Ablehnung unvollstaendiger Spielobjekte ohne Beschaedigung der Save-Datei.

Die neuen Speichertests laufen in einem einmaligen temporaeren Ordner. Ein
Webzugriff, Pester oder ein echter Spieler-Slot sind nicht erforderlich.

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

Seit v0.5.2 ist das Ziel ausdrücklich, das **ursprüngliche Design** zu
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

## 8. Lesbarkeitsgrundsätze und historischer v0.1R-Refactor

v0.1R war ein Lesbarkeits-Refactor auf Basis von v0.1: lange Einzeiler wurden
auf mehrere Zeilen verteilt, lokale Variablen verständlicher benannt und
Kommentare den tatsächlichen Dateien zugeordnet. **Beabsichtigt war keine
Änderung der Spielregeln oder Schnittstellen.** Die offizielle v0.3 setzte
später diesen lesbaren Zweig fort.

Das zeigt sich insbesondere hier:

- **Menüs:** Jede Aktion steht in einem abgegrenzten Block.
- **Kampf:** Auswahl, gültige Aktion, Autosave und Gegenzug sind nachvollziehbar.
- **Depot:** Preisprüfung, Upgrades und Meldungen sind separat lesbar.
- **Strecken:** API-Konvertierung und Offline-Fallback sind kommentiert.
- **Speichern:** Die Rotation der drei Backups ist erklärt.
- **Zugwerte:** Passagier- und Wagenabhängigkeiten sind benannt.

Zum Lernen eignet sich diese Reihenfolge:

1. `Module/System/Initialisierung.ps1`
2. `Module/Zug/Zug.psm1`, dann `Wagen.ps1` und `Werte.ps1`
3. `Module/Speicher/NeuesSpiel.ps1`
4. `Module/Kampf/Regeln/SchadenUndAktionen.ps1`
5. `Module/Kampf/Ablauf/Kampfmenue.ps1`
6. `SBB-JRPG-Main.ps1`

## 9. Funktionen gezielt prüfen und Fehler finden

```powershell
# Module einmal in die aktuelle Session laden
. .\Module/System/Initialisierung.ps1

# Zugwerte isoliert ansehen
$zug = New-Train 'Testzug' 'S' @((New-Wagon 'Second'))
(Get-Stats $zug).Attack

# Speichern nur in einem Testordner ausprobieren
Set-SaveFile (Join-Path $PWD 'test.json')
$spiel = New-Game (Offline-Route)
Save-Game $spiel
Load-Game
```

Bei `CommandNotFoundException` die Importpfade und die Exportliste
`FunctionsToExport` im jeweiligen Manifest pruefen.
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


## Halteplan-Snapshot (v0.8)

`Strecke/FahrplanAPI.ps1` liest die Verbindung und laesst die reine Funktion
`Convert-ConnectionToJourneyRoute` einen Fahrplan-Snapshot erstellen.
`Strecke/Halteplan.ps1` besitzt die Daten- und Zeit-Konvertierung. Nur
`Get-Route` greift auf HTTP zu. `Get-Route $true` erzeugt einen Offline-
Snapshot; `Offline-Route` bleibt die klassische Teststrecke.

`Regeln/HaltEreignisse.ps1` fuehrt den Rundencountdown. Der unveraenderliche
Fahrplan liegt in `Game.Route.JourneyStops`, der veraenderliche
Fortschritt in `Game.Battle.Journey`. Nach dem Gegnerzug ruft
`Kampfmenue.ps1` einmal `Advance-JourneyTurn` auf. Die Station ist nur
in der durch `StationWindowTurn` bezeichneten Spielerrunde verwendbar.

`Strecke/Zugformationen.ps1` kennt die Formation-v2-Felder, ohne freie
JSON-Texte zu durchsuchen. Wenn keine sicheren Klasseninformationen oder
kein gueltiger API-Zugriff vorliegen, benutzt `New-Enemy` weiterhin die
simulierte Formation aus `Daten/Gegnerformationen.psd1`.

**Kompatibilitaet:** Alten `Route.Stages` und `Battle`-Objekten fehlt
`JourneyStops` bzw. `Journey`: Sie werden deshalb weiterhin nach den alten
Stage-/Stationsregeln behandelt. Die gespeicherte JSON-Version bleibt 1.

## Hinweise zur Kompatibilitaet in v0.8.1

- Die aus `Speicher/SaveSchema.ps1` aufgerufene Funktion `Initialize-WagonHealth`
  wird im Manifest `Zug/Zug.psd1` bewusst exportiert. Funktionen in einem
  anderen Modul koennen private Hilfsfunktionen nicht direkt aufrufen.
- Alle PowerShell-Quelldateien besitzen **genau einen UTF-8-BOM**. Zwei BOMs
  koennen Windows PowerShell 5.1 dazu bringen, `#requires` als Befehl statt
  als Kommentar zu lesen. Der Selbsttest prueft dies automatisch.
- Beide ausfuehrbaren Einstiegsskripte (Main und Tests) setzen die
  Windows-Konsolencodepage per `chcp.com 65001` auf UTF-8. Interne
  dot-sourced Dateien veraendern die Codepage nicht separat.



## v0.8.2: Gegner-Balance und UTF-8

`Runden.ps1` berechnet fuer normale Gegnerangriffe eine Prozentzahl auf Basis
der Spielerstufe (55, 65, 75, 85, 95, ab Stufe 6 dann 100). Die Prozentzahl
wird an `Action-Attack` weitergegeben. Dessen optionaler vierter Parameter
`AttackPercentage` hat den Standardwert 100, sodass andere Aufrufe ihre
bisherige Wirkung behalten.

Die gemeinsame UTF-8-Konfiguration liegt seit v0.12.2 in `Module/System/Initialisierung.ps1`.
Main und Tests laden diese Datei per Dot-Sourcing. Keine der internen Module stellt
bei jedem Import die Codepage erneut um.

## v0.9 – Kampfergebnis und Spielunterbrechung

`End-Battle` im Modul `Kampf/Regeln` ist die einzige Funktion, die Sieg,
CHF/XP, Stufen und Niederlagenstrafe verrechnet. Sie protokolliert das
Ergebnis und speichert es. Ein erneuter Aufruf ohne aktiven Kampf bewirkt
keine zweite Auszahlung.

`Complete-BattleWithSummary` in `Kampf/Ablauf/Kampfmenue.ps1` ist ein
**interner Anzeigehelfer**: Erst verrechnet `End-Battle` den Kampf, dann
zeigt er ein dauerhaft lesbares Ergebnis, bis ENTER gedrückt wird.

Die Kampfmenüoption `[6]` speichert den noch aktiven Kampf und gibt
`'Q'` an die aufrufenden Menüs zurück. Der Launcher beendet die aktive
Spielsitzung. Beim erneuten Laden ruft `Play-Game` direkt `Battle-Loop`
mit dem vorhandenen `Game.Battle` auf. Ein Rückzug `[0]` bleibt eine
andere, ausdrücklich aufgebende Spielaktion.

Die Datei `Tests/SpielablaufUndBelohnungen.ps1` prüft Siege, XP, CHF,
Idempotenz sowie das Speichern und Laden eines laufenden Kampfes, ohne
interaktive Eingaben und ohne Internetverbindung.

`Turn-Start` wird vor der Statusanzeige ausgeführt, damit Essen und
Abklingzeit zur aktuellen Runde gehören. Restaurantmeldungen stehen
im Ereignislog statt vor einer gelöschten Bildschirmansicht.


## v0.11 - Bedienbarkeits- und Testschicht

- `Module/Anzeige/Konsole.ps1` besitzt die einheitlichen Hilfeseiten,
  ASCII-HP-Balken und ausfallsichere, optionale Konsolenpulse.
- `Module/Anzeige/Zuganzeigen.ps1` stellt zusätzlich kompakte Zugwerte dar.
- `Module/Depot/DepotHub.ps1` steuert den erstmaligen Tutorialstart, Depot,
  Zug-Builder, Service und Informationsseiten.
- `Module/Depot/DepotMenue.ps1` trennt Shopkategorien; Kaufregeln bleiben
  in denselben bestehenden Funktionen.
- `Module/Kampf/Ablauf/Kampfmenue.ps1` trennt Standard- und Sonderaktionen.
- `TutorialSeen` ist das einzige neue Spielstandfeld (bei neuen Spielen false,
  bei alten Savefiles ohne dieses Feld true).
- `Tests/Benutzerfreundlichkeit.ps1` enthält Offline-Tests zu HP-Bar,
  Animations-Fallback und Tutorialmigration.
- `SBB-JRPG-Tests.ps1 -Demo` prüft die echten Funktionen der v0.10-Wirtschaft,
  Verträge, Wagenfähigkeiten und Persistenz ohne die Konsole zu bedienen.


## CUI ab v0.16
`Konsole/BildschirmLayout.ps1` berechnet zwei Spalten aus der sichtbaren Breite. `Konsole/ZugArt.ps1` rendert die tatsächliche Wagenreihenfolge ohne Zustandsänderungen. Die Höhe entscheidet über Voll- oder Kurzform. `Konsole/Animationen.ps1` enthält optionale Rückmeldungen nach gültigen Aktionen. `Module/System/VollbildStart.ps1` versucht einen separaten Windows-Terminal-Vollbildstart und hat einen Fallback. Die Spielregeln bleiben in ihren bisherigen Modulen.

## Native Darstellung ab v0.17

`Assets/` enthält ausschliesslich visuelle Daten. `VisualDaten.ps1` lädt die Ressourcen, `TerminalStil.ps1` setzt RGB-Stile, `ZugArt.ps1` formatiert echte Wagen, `BildschirmLayout.ps1` richtet nach sichtbarer Breite aus, `Produktansicht.ps1` zeigt Produktkarten und `Animationen.ps1` zeichnet nur ihren reservierten Zeilenbereich neu. Die Kampf- und Depot-Module rufen diese Funktionen auf, ohne visuelle Daten selbst zu berechnen. Keine zweite Programmiersprache und keine Abhängigkeit von externen Modulen.

## Pixel-CUI ab v0.18

`Assets/Sprites/` enthält Standard-, Kompakt-, Mikro- und Umgebungsmasken. `Konsole.ps1` definiert Inhaltsbreite und Rand, `BildschirmLayout.ps1` Karten und Spalten, `ZugArt.ps1` die Pixelmasken. `Handbuch/Einfuehrung` enthält die drei separat lesbaren Einführungsseiten. Die Shopansicht `KaufMenue.ps1` vereint die Produkte, ohne Kaufregeln zu duplizieren.


## Kampfmenü ab v0.18.1

`Module/Kampf/Ablauf/Kampfauswahl.ps1` verwaltet die drei Menüzustände und ordnet Tasten stabilen Aktionsnamen zu. `Kampfmenue.ps1` führt die gewählte Aktion aus. Ein Menüwechsel oder das Handbuch ändern keine Spielwerte. `Format-CuiCardGrid` liefert ANSI-farbige Zeilen mit festgelegten Spaltenbreiten; nicht vorhandene Fortsetzungszeilen bleiben neutral. Das bestehende `BattleLog` enthält nur Meldungen des aktuellen Kampfes, während `EventLog` den allgemeinen Verlauf behält.
