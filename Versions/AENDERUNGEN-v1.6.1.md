# SBB JRPG v1.6.1 – Korrektur der Save-Ersetzung

**Grundlage:** Offizielle v1.6. Die sieben Module, Spielmechaniken und
Speicherdatei-Struktur bleiben erhalten.

## Fehler

Windows PowerShell 5.1 konnte beim Aufruf von `[System.IO.File]::Replace`
den als `$null` uebergebenen dritten Parameter als leere Zeichenkette
interpretieren. Das Ergebnis war `Der Pfad hat ein ungueltiges Format.`.

Das erste Anlegen einer Save-Datei benutzte `File.Move` und funktionierte.
Bei weiteren Speicherungen derselben Datei wurde `File.Replace` verwendet;
dadurch traten Abstuerze im Depot, beim Streckenwechsel, nach Kampfenden und
im Selbsttest auf. Dadurch blieben gespeicherte Werte veraltet.

## Korrektur

- `File.Replace` erhaelt nun einen gueltigen, eindeutigen Backup-Dateipfad.
- Das kurzfristige Austausch-Backup wird nach dem Vorgang entfernt.
- Die bisherigen drei rotierenden Backups bleiben unveraendert.
- Die gueltige temporaere JSON-Datei wird weiterhin vor dem Austausch gelesen.
- Keine Aenderung am Save-Schema oder an Spielregeln, API oder WPF.

## Neue Regressionstests

- Fuenf Speicherungen im selben Slot, mit jeweils anderen Geldwerten und
  anderen `StageIndex`-Werten.
- Pruefung der gespeicherten Werte nach jeder Speicherung.
- Drei rotierende Backups in der korrekten Reihenfolge.
- Keine liegen gebliebenen `.tmp`-/`.previous`-Dateien nach Erfolg.
- Die bisherigen Tests fuer defekte JSON-Dateien, Recovery und Alt-Saves.

## Pruefen

```powershell
.\SBB-JRPG-Tests.ps1 -SelfTest
.\SBB-JRPG-Tests.ps1 -Demo
.\SBB-JRPG-Main.ps1 -Offline -NewGame
```

**Hinweis:** Statische Quelltext-Pruefungen ersetzen keine echten Tests
unter Windows PowerShell 5.1. Das Release sollte erst nach dem Selbsttest
und wiederholtem Speichern im Spiel als stabil betrachtet werden.
