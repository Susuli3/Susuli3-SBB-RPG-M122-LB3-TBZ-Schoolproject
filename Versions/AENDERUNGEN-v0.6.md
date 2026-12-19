# SBB JRPG v0.6 – Stabilität und Architektur

**Grundlage:** Offizielle v0.5.2 mit zusammengefuehrten Root-Dokumenten
und dem unveraenderten Archiv `Versions/`.

## 1. Tests

- Bestehende `-SelfTest`- und `-Demo`-Befehle bleiben erhalten.
- `Tests/Regression.ps1` wird automatisch von `-SelfTest` ausgefuehrt.
- Neue Tests fuer Syntax, Ergebnisobjekte, private Modul-Helfer,
  Datentexte, Speichervalidierung, Backup-Rotation und Wiederherstellung.
- Jeder Speichertest verwendet einen eigenen temporaeren Ordner.

## 2. Kampfaktionen unabhaengig vom Meldungstext

- `Invoke-StationAction` und `Invoke-PassengerItemAction` geben ein Objekt
  mit `Success`, `ConsumesTurn` und `Message` zurueck.
- `Battle-Loop` entscheidet anhand von `ConsumesTurn`, nicht mehr anhand
  der Zeichenketten `Bahnhof:` und `Personen-Item:`.
- Die alten `Use-Station` und `Use-PassengerItem` bleiben als kompatible
  Text-Schnittstellen erhalten. Die bisherigen Meldungen bleiben gleich.

## 3. Speichern und Wiederherstellen

- JSON-Datei wird temporaer erstellt, geprueft und erst danach ersetzt.
- Bei vorhandenem Save atomarer Austausch per `File.Replace` auf Windows.
- Nur gueltige vorherige Saves gehen in die drei rotierenden Backups.
- Beim Laden automatische Suche in backup1, backup2 und backup3, falls
  das Hauptfile fehlt oder ungueltig ist.
- Save-Schema weiterhin Version 1, kompatibel zu vorhandenen Spielstaenden.

## 4. Datentabellen

- Wagen- und Depot-Beschreibungen aus ihren `.psd1`-Vorlagen.
- Maximalwert der Compliance-Stufe zentral in `Upgrades.psd1`.
- Bahnhof-Reparatur liest bestehende HP-Faktoren aus `Wagentypen.psd1`.
- Preise, Kampfmechanik und angezeigte Texte bleiben erhalten.

## 5. Modulgrenzen

- Die Exporte stehen nur noch in `FunctionsToExport` der sieben Manifeste.
- Das Zug-Modul ermittelt Wagen-Namen selbst; Anzeige verwendet den
  gleichen Helfer. Damit keine Rueckabhaengigkeit auf Anzeige.
- Der bisherige interne, aber direkt getestete Formatierer
  `Format-SimpleMenuOption` wird explizit exportiert.
- Die Modul-Versionen dokumentieren diesen Stand getrennt.

## Bewusst verschoben

- Keine Aenderung an Swiss Transport API, Occupancy oder Formationen.
- Keine WPF-Integration und kein GUI-Redesign.
- Keine Aenderung von Spielbalance, JSON-Feldnamen oder Depot-Preisen.
- Keine Emojis in Spieldateien und Dokumentation.

## Nach dem Entpacken

```powershell
.\SBB-JRPG-Tests.ps1 -SelfTest
.\SBB-JRPG-Tests.ps1 -Demo
.\SBB-JRPG-Main.ps1 -Offline -NewGame
```

**Wichtig:** Der echte Windows-PowerShell-5.1-Laufzeittest ist auf dem
Zielrechner erforderlich. Statische Dateivergleiche ersetzen ihn nicht.
