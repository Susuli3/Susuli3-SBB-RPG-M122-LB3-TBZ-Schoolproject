# SBB JRPG v1.5.2 – Dynamische Ausrichtung ohne Tabellen (M122)

Das Spiel besteht aus sieben PowerShell-Modulen (`.psm1`), sieben
Modulmanifesten (`.psd1`) und gut lesbaren Implementierungsdateien (`.ps1`).
Die Spiellogik ist weiterhin für Windows PowerShell 5.1 geschrieben.

## Layout in v1.5.2

`Module/Anzeige/Raster.ps1` berechnet alle relevanten Abstaende.
Das Ergebnis soll **wie die urspruenglichen Menues** aussehen, nicht wie eine
neue Tabelle mit Spaltenkoepfen.

- `Format-MenuOptions` berechnet Taste, Artikel, Preis und Beschreibungsanfang.
  Die Depot-Kategorien erhalten dieselben Breiten durch `WidthOptions`.
- `Format-WagonRows` richtet alle Wagen **gemeinsam** aus. In engen Fenstern
  zeigt es die Wagen immer in derselben mehrzeiligen Form.
- `Format-InlineFields` haelt beschriftete Zug- und Kampfwerte zusammen, soweit
  sie ins aktuelle Fenster passen.
- `Show-MenuOption` bricht auch lange einzelne Optionen um.
- Meldungen koennen umbrochen werden, ohne den gespeicherten Text zu aendern.
- Kein `Format-Grid` oder `Show-Grid`, keine neuen Tabellenkoepfe, keine Emojis.

**Wichtig:** Spielregeln, Depotpreise, API-Verhalten und JSON-Saves sind
gegenueber v1.5.1 unveraendert. Die veraenderten Dateien stehen in
`AENDERUNGEN-v1.5.2.md`.

## Schnellstart

Entpacken, dann im Ordner `SBB-JRPG` PowerShell öffnen:

```powershell
.\SBB-JRPG-Main.ps1 -NewGame
.\SBB-JRPG-Main.ps1 -Offline -NewGame
.\SBB-JRPG-Tests.ps1 -SelfTest
.\SBB-JRPG-Tests.ps1 -Demo
```

- **`-NewGame` ohne `-Offline`:** versucht die Swiss Transport API und verwendet bei Fehlern die Offline-Strecke.
- **`-Offline`:** verwendet bewusst die Beispieldaten und macht keinen Fahrplanaufruf. Die Quelle wird als `OFFLINE (manuell)` angezeigt.
- **`-SelfTest`:** prüft Spielregeln, Manifeste, Datentabellen und Quellkennzeichnungen. **Keine Bildschirmbereinigung** im Testlauf.
- **`-Demo`:** zeigt die Regeln anhand eines Beispiels, ohne Interaktion.
- Ohne `-NewGame` öffnet der Launcher einen vorhandenen Spielstand oder legt einen neuen an.

Der Startparameter `-SavePath` bleibt erhalten:

```powershell
.\SBB-JRPG-Main.ps1 -Offline -NewGame -SavePath '.\saves\mein-zug.json'
```

Beim ersten Start ohne `-SavePath` lässt dich das Spiel einen Slot auswählen bzw. anlegen.

## Projektaufbau

```text
SBB-JRPG/
├── SBB-JRPG-Main.ps1                 Spiel starten
├── SBB-JRPG-Tests.ps1                SelfTest / Demo
├── SBB-JRPG-Core-Modules-Router.ps1  Importiert die 7 .psd1-Manifeste
├── Module/
│   ├── Zug/
│   │   ├── Zug.psd1                  Modulmanifest
│   │   ├── Zug.psm1                  Zug-/Passagier-Modul
│   │   ├── Wagen.ps1
│   │   ├── Werte.ps1
│   │   └── Passagiere.ps1
│   ├── Anzeige/
│   │   ├── Anzeige.psd1                  Modulmanifest
│   │   ├── Anzeige.psm1
│   │   ├── Konsole.ps1
│   │   ├── Raster.ps1                Dynamische Textausrichtung und Umbruch
│   │   ├── Meldungen.ps1
│   │   └── Zuganzeigen.ps1
│   ├── Speicher/
│   │   ├── Speicher.psd1                  Modulmanifest
│   │   ├── Speicher.psm1
│   │   ├── NeuesSpiel.ps1
│   │   ├── Speicherdateien.ps1
│   │   └── SaveSchema.ps1
│   ├── Strecke/
│   │   ├── Strecke.psd1                  Modulmanifest
│   │   ├── Strecke.psm1
│   │   ├── Streckenmodelle.ps1
│   │   ├── OfflineStrecken.ps1
│   │   ├── FahrplanAPI.ps1
│   │   └── Zugformationen.ps1
│   ├── Kampf/
│   │   ├── Regeln/
│   │   │   ├── Regeln.psd1                  Modulmanifest
│   │   │   ├── Regeln.psm1
│   │   │   ├── SchadenUndAktionen.ps1
│   │   │   ├── BahnhofJoker.ps1
│   │   │   ├── Billetkontrolle.ps1
│   │   │   ├── GegnerKI.ps1
│   │   │   └── KampfstartUndEnde.ps1
│   │   └── Ablauf/
│   │       ├── Ablauf.psd1                  Modulmanifest
│   │       ├── Ablauf.psm1
│   │       ├── Runden.ps1
│   │       └── Kampfmenue.ps1
│   └── Depot/
│       ├── Depot.psd1                  Modulmanifest
│       ├── Depot.psm1
│       ├── DepotService.ps1
│       └── DepotMenue.ps1
├── README.md
└── CODE-GUIDE.md
```

## Was bleibt gleich?

- HP-Schaden vermindert nicht direkt den Angriff.
- Entfernte Passagiere können HP und Angriff vermindern.
- Entgleiste Wagen verlieren ihre Effekte bis zur Wiederanbindung; zwischen Bahnhof-Aktionen muss ein eigener Zug liegen.
- Die Billetkontrolle ist eine Person/Fähigkeit mit Zufallseffekten.
- Gegneraktionen, Kampf-/Depot-Bildschirm und Zug-Evolution bleiben wie zuvor.
- Niederlage führt ins Depot mit 0 HP; erst Service `[8]` stellt den Zug wieder her.
- Automatisches Speichern, drei rotierende Backups pro Spielstand und separate Save-Slots bleiben erhalten.
- API-Aufruf und Offline-Fallback bleiben erhalten; Live-Formationen sind weiterhin experimentell.
- Das JSON-Schema bleibt Version 1. Alte Saves werden über `Update-SaveSchema` ergänzt.

## Was ist neu?

Die Module besitzen ihren **eigenen Skriptbereich**. Deshalb setzt der Launcher den Pfad
über `Set-SaveFile` und den API-Start/Zielort über `Set-RouteEndpoints`.
Der Speichermodul-Code greift **nicht mehr** auf die Variable `$script:SaveFile` der Main-Datei zu.
Beim Slot-Wechsel wird `Set-SaveFile` erneut aufgerufen.

Die Depot-Wiederherstellung wurde in `Repair-TrainAtDepot` ausgelagert, sodass sie
direkt getestet werden kann. Das Depotmenü nutzt diese Funktion weiterhin bei Option `[8]`.

## Bestehende Spielstände sicher übernehmen

1. **Den alten Ordner behalten** (nicht sofort überschreiben).
2. Den neuen ZIP in einen separaten Ordner entpacken.
3. `saves/` und die zugehörigen `backups/` aus der alten Version in denselben
   relativen Ordner der neuen Version kopieren, falls vorhanden.
4. Erst `-SelfTest`, dann eine **neue** Test-Speicherdatei ausprobieren.
5. Wenn alles funktioniert, die vorhandenen Save-Slots testen.

**Rollback:** Das separat bereitgestellte Legacy-ZIP enthält die alte `.ps1`-Struktur.
Einfach dieses ZIP in einen neuen Ordner entpacken und dort die bisherigen JSON-Saves verwenden.

## Prüfung / Einschränkungen

Die Dateien wurden statisch auf Importpfade, Funktionszuordnung, Exporte und Referenzen
überprüft. **Windows PowerShell 5.1 kann in der aktuellen Arbeitsumgebung nicht ausgeführt werden.**
Die zusätzliche Selbstprüfung muss deshalb auf deinem Windows-PC laufen. Die bisherige .ps1-Version mit Offline-Strecken ist als Rollback verfügbar.
Deren letzte Offline-Änderung wurde hier ebenfalls nicht in PowerShell ausgeführt.

## Modulmanifeste (.psd1)

Jedes der sieben Module hat jetzt eine gleichnamige `.psd1` neben seiner `.psm1`:

- **`.psd1`**: Name, Version `1.0.0`, GUID, Beschreibung, Mindestversion PowerShell 5.1, oeffentliche Funktionen und Dateiliste.
- **`.psm1`**: Eigener Modul-Scope, Abhaengigkeiten, interne `.ps1` laden und Funktionen exportieren.
- **Interne `.ps1`**: Die eigentliche Spielelogik. Sie bleiben unveraendert und sind keine eigenen Module.

Der Router und die Modul-Abhaengigkeiten importieren jetzt die `.psd1`-Dateien. So wird die Manifest-Metadatenverwaltung auch wirklich verwendet. `FunctionsToExport` steht sowohl im Manifest als auch in `Export-ModuleMember`: Bei einer neuen oeffentlichen Funktion **beide Listen ergaenzen**. Die `FileList` ist rein beschreibend; die `.psm1` laedt die Unterdateien weiter selbst.

Aufruf in Windows PowerShell 5.1:

```powershell
Test-ModuleManifest .\Module\Zug\Zug.psd1
. .\SBB-JRPG-Core-Modules-Router.ps1
Get-Module Zug | Select-Object Name,Version,Path
```

**Signaturen:** Diese ZIP enthaelt Quellcode ohne deine persoenlichen Authenticode-Signaturen. Wenn du eine signierte Release-Version erstellen willst, signiere die `.ps1`, `.psm1` und neuen `.psd1` erst nach dem Bearbeiten und Testen. Signiere nicht die Entwicklungsdateien, wenn du sie laufend aenderst.

## v1.3: Konventionelle Modulmanifeste und lesbare Datentabellen

Siehe `START-HIER.md` fuer eine kurze Erklaerung zu den sechs Daten-`.psd1`
(in `Daten/`), den gleichnamigen Modulmanifesten und den unveraenderten
Spielbefehlen. In der offiziellen v1.3 sind Manifestnamen und Verweise im PowerShell-Standard.

## v1.4: Klare Herkunftsmeldungen und Depot-Ausrichtung

- Nach `Neue Route` steht im Ereignisprotokoll **LIVE-API**,
  **OFFLINE (manuell)** oder **OFFLINE (API-Fallback)** statt einer generischen Meldung.
- Die Quellkennzeichnung bleibt in neuen Savefiles erhalten.
  Alte Offline-Spielstände erscheinen weiterhin als `OFFLINE (simuliert)`.
- Das Depot nutzt für alle Produkte dieselbe Spaltenformatierung;
  die Menütasten stehen auf derselben Position.
- Personengruppen-Aktionen verwenden dieselbe Menühilfe wie andere Menüs.
- Die bisherigen Kampf-/Depot-Regeln, Preise und JSON-Schema-Version bleiben gleich.
