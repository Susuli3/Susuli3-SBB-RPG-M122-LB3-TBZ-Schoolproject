> **Historisch (v1.5):** Die Tabellenansicht wurde in v1.5.1 korrigiert. Siehe `AENDERUNGEN-v1.5.1.md`.

# SBB JRPG v1.5 – Einheitliche Raster für Konsolenanzeigen

## Was hat sich geändert?

1. **Neues `Module/Anzeige/Raster.ps1`:** Berechnet Spaltenbreiten aus
   den tatsächlichen Werten. Der Umbruch passt sich der Konsolenbreite an.
   In sehr schmalen Fenstern erfolgt eine senkrechte Darstellung.
2. **Züge und Wagen:** `Show-Train` und `Show-DepotTrainSummary` verwenden
   dieselben Spalten. Auch Reparaturfortschritt wird angezeigt.
3. **Depot:** Angebote werden pro Kategorie zusammen als Tabelle formatiert.
   Preise, Bezeichnungen, Status und Wirkungen sind konsistent ausgerichtet.
4. **Weitere Anzeigen:** Kampfwerte, Inventar, Strecke, Savefile-Auswahl,
   Fortschritt und Wagendetails verwenden dieselbe Rasterfunktion.
5. **Prüfbar:** `Format-Grid` liefert reine Textzeilen. Neue Selbsttests
   prüfen Spaltenausrichtung und Umbruch bei schmalen Fenstern.
6. **Fensterbreite:** Haupt- und Zwischenüberschriften passen sich
   der aktuellen Terminalbreite an.

## Was bleibt gleich?

- **Alle Spielfunktionen, Preise, Wahrscheinlichkeiten, Turn-Abläufe und Saves**
- Sieben Module, sieben Modulmanifeste und sechs Datentabellen
- API-Priorität, Offline-Fallback und Anzeige der Datenquelle
- `-NewGame`, `-Offline`, `-SelfTest`, `-Demo`, Autosave und Backups
- Keine Emojis in den Spieltexten oder im Quellcode

## Einfache Demonstration

```powershell
$zeilen = @(
    [pscustomobject]@{ Wagen = 1; Typ = '2. Klasse'; Passagiere = '20/40'; Status = 'aktiv' }
    [pscustomobject]@{ Wagen = 3; Typ = 'Restaurant'; Passagiere = '0/0'; Status = 'aktiv' }
)
Show-Grid -Columns @('Wagen','Typ','Passagiere','Status') -Rows $zeilen
```

Die obere Ansicht liest alle Breiten aus den Daten. Die Spalte `Typ` bleibt
also auch bei einem Doppelstockwagen korrekt ausgerichtet.

## Laufzeitprüfung

```powershell
.\SBB-JRPG-Tests.ps1 -SelfTest
.\SBB-JRPG-Tests.ps1 -Demo
.\SBB-JRPG-Main.ps1 -Offline -NewGame
```

**Hinweis:** Die ZIP-Struktur wurde geprüft. Ein echter Windows-PowerShell-5.1-
Laufzeittest konnte hier nicht durchgeführt werden. Die bisherige v1.4
als Rollback behalten.
