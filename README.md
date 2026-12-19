# SBB JRPG – PowerShell-Projekt (M122)

Dieses Projekt ist ein kleines, spielbares **CLI-Prototyp-Spiel in PowerShell 5.1**. Die Regeln sind in kommentierte Dateien gegliedert, damit ihr sie in der Schule nachvollziehen und erklären könnt.

## Dateistruktur

```text
SBB-JRPG/
├── SBB-JRPG-Main.ps1         # Startmenü, Save-Auswahl, Startparameter
├── SBB-JRPG-Core-Modules-Router.ps1 # Lädt die Core-Dateien
├── SBB-JRPG-Tests.ps1        # Unabhängige Tests + Demo (ohne Clear-Host)
├── Core/
│   ├── 01-KonsolenUI.ps1     # Texte, Menüs, Zug- und Statusanzeigen
│   ├── 02-ZugUndPassagiere.ps1 # Wagen, Kapazitäten, HP/Angriff
│   ├── 03-StreckenUndAPI.ps1 # Live-Fahrplan, Formationen, Gegner
│   ├── 03a-OfflineStrecken.ps1 # Offline-Strecken und API-Fallback
│   ├── 04-Spielstand.ps1     # JSON-Saves, Backups, Startspiel
│   ├── 05-Kampfregeln.ps1    # Angriffe, Kontrollen, Joker, Sieg/Niederlage
│   ├── 06-Kampfablauf.ps1    # Interaktive Kampfschleife
│   └── 07-Depot.ps1          # Shop, Einkäufe und Evolutionen
└── CODE-GUIDE.md             # Lernhilfe: Funktionen und Datenfluss
```

**Wichtig:** Die beiden Startskripte brauchen `SBB-JRPG-Core-Modules-Router.ps1` **und** den gesamten `Core`-Ordner. Keine der Dateien in `Core/` muss direkt gestartet werden.

## Starten

PowerShell im Projektordner öffnen:

```powershell
# Spiel starten, Spielstand auswählen (Offline-Modus zum Testen)
.\SBB-JRPG-Main.ps1 -Offline

# Bewusst einen neuen Spielstand anlegen/überschreiben:
.\SBB-JRPG-Main.ps1 -Offline -NewGame

# Gleiche Tests wie vorher (Tests und Demo löschen die Konsole NICHT)
.\SBB-JRPG-Tests.ps1 -SelfTest
.\SBB-JRPG-Tests.ps1 -Demo

# Live-Fahrplan ausprobieren (wechselt bei Fehler auf Offline)
.\SBB-JRPG-Main.ps1 -From 'Zürich HB' -To 'Bern'
```

**Achtung:** `-NewGame` ersetzt den Inhalt des ausgewählten Save-Slots. Wenn du deinen bisherigen Spielstand behalten willst, starte ohne `-NewGame` oder wähle einen anderen Slot.

## Was wurde angepasst?

- **Niederlage:** HP bleiben bei 0. Danach öffnet sich das Depot; Service `[8]` stellt den Zug wieder her. Der Zustand wird automatisch gespeichert.
- **Wichtige Unterscheidung:** HP-Schaden verändert den Angriff nicht. Werden Passagiere entfernt, sinken HP-Obergrenze und möglicherweise Angriff.
- **Gut lesbare Begriffe:** In der Anzeige steht ausgeschrieben **Passagiere**.
- **Module:** Regeln, Benutzeroberfläche, API, Speichern und Depot sind getrennte Dateien.
- **Kommentare:** Jede Funktion ist mit ihrer Aufgabe dokumentiert; komplizierte Regeln sind auch im Funktionskörper erklärt.
- **Tests:** Die Selbsttests prüfen Depot-Rückkehr, HP 0 nach Niederlage und Save-Kompatibilität.
- **Keine Bildschirm-Löschung in Tests:** Die Konsole wird nur in der spielbaren CLI geleert.

## Spielregeln (der derzeitige Prototyp)

| Mechanik | Bedeutung |
|---|---|
| 2. Klasse | 40 Plätze pro Stock; je Passagier 2 MaxHP und 0.35 Angriffsbeitrag |
| 1. Klasse | 24 Plätze pro Stock; je Passagier 1.3 MaxHP und 1.05 Angriffsbeitrag |
| Restaurant | 0 Plätze, produziert bei aktivem Wagen 1 Essen/Runde |
| Normale Attacke | Reduziert gegnerische HP; ohne Passagierverlust |
| Ticket-Kontrolle | Chance auf Busse, kurzzeitigen Angriffsmalus oder Fahrgastentfernung |
| Rangiermanöver | Kostet 2 Energie; zurzeit 60% Wahrscheinlichkeit, Zielwagen zu entgleisen |
| Entgleister Wagen | Trägt keine Werte/Effekte mehr bei, bis er wieder angehängt wird |
| Bahnhof-Joker | Nur mit Upgrade und auf Bahnhof-Stages; nicht in zwei eigenen Zügen nacheinander |
| Wiederanhängen | 2 erfolgreiche Joker-Nutzungen, die nicht aufeinanderfolgen dürfen |
| Doppeldecker | Verdoppelt die Kapazität eines 1.-/2.-Klasse-Wagens |
| Zug-Evolution | S -> IR: CHF 90; IR -> IC: CHF 140; im PoC vor allem Kategorie/Name |
| Niederlage | CHF 10 Strafe, zurück ins Depot, HP 0 bis Service `[8]` |

Wagen besitzen **noch keine einzelnen HP-Leisten**. Die Entgleisung folgt derzeit aus dem Spezialangriff und nicht aus einem individuellen „Wagen stirbt“-Ereignis.

## Spielstände und Backups

- Interaktiv können mehrere Slots im Ordner `saves/` gewählt/erstellt werden.
- Autosave erfolgt nach Kämpfen und den wichtigen Änderungen an Zug/Depot/Runde.
- Bestehende Save-Versionen werden im Unterordner `backups/` als `*.backup1.json` bis `*.backup3.json` rotiert.
- Die JSON-Struktur bleibt **Version 1**, damit bestehende Spielstände weiter lesbar sind.
- Man kann `-SavePath` benutzen, um eine bestimmte Datei direkt anzugeben.

## Was ist echt und was ist simuliert?

- **Echt, sofern API erreichbar:** Abfrage von Fahrplan-/Haltestelleninformationen über die Swiss Transport API.
- **Experimentell:** Formations-Adapter mit optionalem Schlüssel und Zugnummer; unbekannte Merkmale werden nicht geraten.
- **Simuliert:** Fahrkarten-Gültigkeit, Kampfschaden, Baustellen auf der Offline-Route, Gegnerformationen als Fallback, alle RPG-Balancing-Werte.
- Der **GTFS-RT-Service-Alerts-Feed** für echte Baustellen ist noch nicht eingebunden.

## Prüfen

```powershell
.\SBB-JRPG-Tests.ps1 -SelfTest
```

Die Tests prüfen die wichtigsten Einzelregeln und die Depot-Rückkehr nach Niederlage. Sie ersetzen **keinen vollständigen spielerischen Test**. Bei Problemen bitte die Fehlermeldung mitsamt Funktionsname angeben.

**Ausführung:** Die Dateien sind für Windows PowerShell 5.1 als UTF-8 mit BOM gespeichert. Das Refactoring wurde statisch geprüft; eine echte Ausführung ist in dieser Umgebung nicht möglich. Vor der Abgabe muss der Selbsttest auf deinem Windows-PC laufen.


## Fix: ReturnToDepot (November 2026)

- Neue und alte Savefiles enthalten nun `ReturnToDepot` und `EnemyEventLog`.
- Nach Niederlage bleiben HP bei 0; `Main.ps1` öffnet das Depot. Service `[8]` stellt den Zug wieder her.
- Die Selbsttests prüfen Niederlage, Persistenz, alte Saves und Gegner-Meldungen.
- Für die Installation nur die Skripte austauschen; vorhandene `saves/` und `backups/` beibehalten.

## Separate Offline-Strecken

`Core/03a-OfflineStrecken.ps1` enthält jetzt die Offline-Funktion `Offline-Route`.
Das sind **simulierte** Strecken; die vorhandene 3-Etappen-Strecke ist unverändert.
Du kannst ihre Stationen, Verspätungen, Auslastung und Baustellen hier bearbeiten.
Die Datei wird über `SBB-JRPG-Core-Modules-Router.ps1` geladen und nicht direkt gestartet.

- `-NewGame` (ohne `-Offline`): API-Versuch zuerst; bei Fehler `Offline-Route`.
- `-Offline -NewGame`: `Offline-Route` sofort, ohne HTTP-Anfrage.
- Ohne `-NewGame`: ausgewählter vorhandener Spielstand wird geladen und die gespeicherte Strecke genutzt.

Ein neuer Spielstand überschreibt den ausgewählten Slot. Verwende fuer Tests einen neuen Slot.
