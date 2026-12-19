# SBB JRPG – Code-Guide für M122

## 1. Wie startet die Anwendung?

1. `SBB-JRPG-Main.ps1` erhält Startparameter wie `-Offline`, `-From`, `-To` und `-SavePath`.
2. Der Hauptcode ruft `. SBB-JRPG-Core.ps1` auf. Der Punkt und das Leerzeichen bedeuten **Dot-Sourcing**: Funktionen werden in den aktuellen PowerShell-Bereich geladen.
3. Der Core-Loader liest sieben Dateien aus dem Unterordner `Core/`. Er beginnt selbst keinen Kampf.
4. Main zeigt bei Bedarf die Save-Auswahl und lädt einen existierenden Spielstand. Sonst erzeugt `New-Game` einen neuen.
5. Eine Schleife zeigt das Hauptmenü. Das Depot wird mit `Depot-Loop` geöffnet, ein Kampf mit `Begin-Battle` und `Battle-Loop` gestartet.
6. `SBB-JRPG-Tests.ps1` importiert denselben Loader, startet aber nur Prüfungen. So wird die produktive Kampfmechanik geprüft statt einer zweiten Kopie.

## 2. Was ist ein PowerShell-Objekt?

Der Prototyp speichert den Zustand in `PSCustomObject`-Objekten. Punktnotation liest Eigenschaften: `$Game.Player.HP` bedeutet *HP des Spielerzugs*.

| Objekt | Wichtige Felder | Zweck |
|---|---|---|
| `$Game` | `Player`, `Route`, `Battle`, `Level`, `Wins`, `Losses`, `StageIndex`, `StationUnlocked` | Ganzer Spielstand |
| `$Game.Player` | `Wagons`, `HP`, `Energy`, `Food`, `Money`, `InspectorUpgrade` | Spielerzug |
| `$Wagon` | `Kind`, `Decks`, `Capacity`, `Passengers`, `InvalidTickets`, `Derailed`, `RepairProgress` | Ein einzelner Wagen |
| `$Game.Route` | `Stages`, `Category`, `Formation`, `Source` | Strecke und API-/Offline-Daten |
| `$Game.Battle` | `Enemy`, `Turn`, `TurnStarted` | Laufender Kampf; ausserhalb `null` |

**Wichtig:** `Get-Stats` berechnet Werte aus den Wagen neu. Die angezeigten Werte werden nicht alle dauerhaft in das Savefile geschrieben.

## 3. Aufbau der Module

### `01-KonsolenUI.ps1`

- `Say`: Text ausgeben. `Show-Section` / `Show-Subsection`: Überschriften.
- `Show-BattleSummary`: HP, Angriff, **Passagiere**, Energie und Essen werden im Kampf automatisch angezeigt.
- `Show-Train`: detaillierte Zugliste; `Show-DepotTrainSummary`: kompakte Shop-Anzeige.
- `Read-Choice`: benutzt `Read-Host`, bereinigt die Eingabe für `switch`.
- `Clear-ScreenSafe`: leert nur den interaktiven Spielbildschirm. **Tests rufen das nicht auf.**

### `02-ZugUndPassagiere.ps1`

- `New-Wagon` und `New-Train` erstellen die Ausgangsobjekte.
- `Get-Stats` addiert pro **nicht entgleistem** Wagen die Beiträge der Passagiere.
- In der 2. Klasse bringt eine Person 2 MaxHP und 0.35 Angriff, in der 1. Klasse 1.3 MaxHP und 1.05 Angriff.
- Die Summe wird für MaxHP aufgerundet und für Angriff abgerundet; beide haben mindestens den vorgesehenen Grenzwert.
- `Deal-Damage` (in Kampfregeln) senkt nur die gespeicherten aktuellen HP. **Der Angriff bleibt gleich.**
- `Eject-Passengers` verändert die Personenzahl in Wagen; dadurch ändern sich MaxHP und Angriff.
- `Derail-Wagon` setzt `Derailed = $true`; diese Wagen werden in `Get-Stats` ignoriert.
- `Add-Passengers` lädt Reisende auf; bei der Option Überfüllung sind maximal 125% pro Wagen erlaubt.

**Beispiel:** Ein 2.-Klasse-Wagen hat 10 Passagiere: 20 MaxHP und 3.5 Angriff vor der Abrundung der Zugsumme. Nach 5 reinem HP-Schaden bleibt der Angriff gleich. Nach Auswurf von 2 Personen sinkt dieser Wagenbeitrag auf 16 MaxHP und 2.8 Angriff.

### `03-StreckenUndAPI.ps1`

- `Get-Route` ruft die Swiss Transport API per `Invoke-RestMethod` auf und erstellt daraus drei vereinfachte Stages.
- `Offline-Route` ist die immer verfügbare Teststrecke.
- `Get-FormationTypes` ist experimentell und benötigt bei Echtbetrieb ein API-Token und eine konkrete Zugnummer.
- `New-Enemy` wählt nach Möglichkeit erkannte Wagentypen, sonst feste Muster je Zugklasse. Belegung beeinflusst teilweise die generierte Passagierzahl.

### `04-Spielstand.ps1`

- `New-Game` startet mit einem S-Bahn-Zug, Geld und einer Strecke.
- `Save-Game` serialisiert das Game-Objekt mit `ConvertTo-Json` in eine `.json`-Datei.
- `Load-Game` lädt es mittels `ConvertFrom-Json`.
- `Write-SaveBackup` verschiebt die **vorherigen** drei Speicherstände (`backup1` ist der jüngste).
- Nach einer Niederlage speichert `End-Battle` den Zug mit 0 HP und markiert `ReturnToDepot = true`. Erst der Depot-Service füllt HP und Passagiere auf.

### `05-Kampfregeln.ps1`

- `Action-Attack`: Basis-Angriff abhängig von Wagen, dazu Baustellen-, Verspätungs- und Zufallseinfluss.
- `Inspector-Check`: zufällige Billetkontrolle mit kleineren Bussen/Status-Effekten oder Passagierauswurf.
- `Action-Derail`: kostet 2 Energie; der Zielwagen entgleist derzeit mit 60% Chance.
- `Use-Station`: führt Bahnhof-Joker aus. Der Joker darf nicht in zwei aufeinanderfolgenden **eigenen** Runden verwendet werden.
- `Enemy-Turn`: einfacher KI-Zufallsentscheid.
- `End-Battle`: verarbeitet Sieg/Niederlage. Bei Verlust bleiben 0 HP, bis der Spieler den Depot-Service ausführt.

### `06-Kampfablauf.ps1`

- `Battle-Loop` zeigt die Aktionen und liest die Wahl.
- Nur erfolgreiche Aktionen setzen `$used = $true`; Fehler verbrauchen keinen Zug.
- Danach folgt bei laufendem Kampf der Gegnerzug und die nächste Runde.
- Wichtig: `TurnStarted` verhindert das doppelte Ausführen von Rundeneffekten nach einem Speichern/Laden.

### `07-Depot.ps1`

- `Buy-Item` prüft, ob das Geld reicht, und zieht dann den Kaufpreis ab.
- `Depot-Loop` bietet Wagenkäufe, Doppelstock-Umbau, Compliance, Bahnhof-Joker, Zug-Evolution, Service und Passagiergruppen.
- Der Zug-Evolutionspreis ist **nicht zufällig**: S → IR kostet 90, IR → IC kostet 140 CHF.
- Das Depot speichert den geänderten Zustand automatisch.

## 4. Was passiert bei einer Niederlage?

```text
HP des Spielerzugs fällt auf 0
         ↓
Battle-Loop ruft End-Battle auf
         ↓
Geld −10 CHF, Niederlage +1, Route endet
         ↓
Restore-Wagons: alle entgleisten Wagen wieder aktivieren
         ↓
Spieler-HP = 0, ReturnToDepot = true
         ↓
Battle = null, Save-Game schreibt JSON (+ Backup)
         ↓
Main erkennt ReturnToDepot und öffnet Depot sofort
         ↓
Depot [8]: Passagiere/HP/Energie auffüllen (manuell)
```

Die Niederlage ergänzt **keine Passagiere**. Nur der explizit gewählte Depot-Service füllt sie wieder auf (85% Kapazität), danach werden die HP auf den daraus errechneten Maximalwert gesetzt. Wer ohne Service das Depot verlässt, kann mit 0 HP keinen neuen Kampf starten.

## 5. Wie funktionieren die Tests?

`SBB-JRPG-Tests.ps1 -SelfTest` erstellt Objekte ohne Benutzerinteraktion, ruft Funktionen auf und prüft Bedingungen mit `Assert-True`.

- Beispiel: HP-Schaden verändert Angriff nicht.
- Beispiel: Auswurf vermindert Fahrgäste und Angriff.
- Beispiel: Wiederanhängen erfordert zwei nicht-konsekutive Joker-Aktionen.
- **Neuer Test:** Nach `End-Battle` im Verlustfall bleiben 0 HP. Der gespeicherte Zustand leitet ins Depot, und erst der Service heilt.

Ein bestandener Selbsttest beweist nur die **abgedeckten Regeln**, nicht das komplette Spiel.

## 6. Begriffe, die ihr bei der Präsentation erklären könnt

- **Dot-Sourcing (`. <Pfad>`):** Lädt Funktionen aus einer anderen PowerShell-Datei in denselben Bereich.
- **PSCustomObject:** Einfaches Objekt mit benannten Eigenschaften.
- **Array (`@(...)`):** Geordnete Liste, zum Beispiel die Wagen.
- **`switch`:** Fallunterscheidung nach einer Menüauswahl.
- **`foreach`:** Wiederholt eine Aktion für jeden Wagen.
- **`Invoke-RestMethod`:** HTTP-Abfrage einer API; JSON-Antwort wird zu PowerShell-Objekten.
- **`ConvertTo-Json` / `ConvertFrom-Json`:** Spielstand in eine Datei schreiben beziehungsweise daraus laden.
- **`[Math]::Min/Max/Floor/Ceiling`:** Grenzen einhalten, Werte abrunden oder aufrunden.
- **`Get-Random`:** Zufallsereignisse simulieren, z.B. Kontrollen.
- **Autosave:** Speichert automatisch nach entscheidenden Zustandsänderungen.
- **Backup-Rotation:** Nur die letzten drei vorigen Save-Versionen bleiben erhalten.

## 7. Noch nicht implementiert

- Pro-Wagen-HP und automatische Entgleisung beim Verlust dieser HP (aktuell Spezialaktion).
- Fertige GUI und Multiplayer.
- Verlässliche Echtzeit-Baustellenwarnungen aus der offiziellen Incident-API.
- Vollständige reale Wagenformationen für sämtliche Züge.
- Umfassende Balance- und Integrationstests.

**Projektziel:** Erst die Funktionen verstehen und stabilisieren, danach die grafische Oberfläche anhand des draw.io-Mockups aufbauen.

## 8. Depot-Rückkehr und neue Gegner-KI

**Niederlage:** In `05-Kampfregeln.ps1` setzt `End-Battle` den Wert `ReturnToDepot = true`, hält HP auf 0 und speichert. `Main.ps1` erkennt das Flag und öffnet sofort `Depot-Loop` — auch nach Neustart. Ausserhalb eines Kampfes verhindert die Main-Schleife, dass ein Zug mit 0 HP einen neuen Kampf beginnt. Der kostenlose `[8] Service` ruft `Repair-TrainAtDepot` in `07-Depot.ps1` auf, füllt wieder Passagiere auf 85% der Kapazität, reaktiviert Wagen und setzt HP/Energie auf Maximalwerte. Geld und Upgrades bleiben erhalten.

**Gegner-Stärke:** In `02-ZugUndPassagiere.ps1` besitzt jeder Zug `AttackMultiplier` (normal 1.0), und `Get-Stats` bezieht ihn in den sichtbaren Angriffswert ein. In `03-StreckenUndAPI.ps1` bestimmt `New-Enemy` den Faktor beim Kampfbeginn anhand von Spielerangriff, Level und Strecke; er bleibt während des Kampfs konstant. Die Grenzen sind 0.90 bis 2.25.

**KI:** `Select-EnemyAction` in `05-Kampfregeln.ps1` nimmt eine Ganzzahl 1–100 entgegen. 1–12: Billetkontrolle, 13–24: Entgleisung, 25–30: Restaurant, 31–100: Angriff. Ist die Spezialaktion nicht verfügbar, greift der Gegner normal an. Die Entscheidung ist dadurch deterministisch testbar.

**Gegner-Meldungen:** `Enemy-Turn` schreibt die Aktion in das eigene `EnemyEventLog` mittels `Add-EnemyLog` (in `01-KonsolenUI.ps1`). `Show-BattleLogs` zeigt je zwei eigene und gegnerische Meldungen getrennt. `EnemyEventLog` wird mit JSON gespeichert; alte Saves ohne dieses Feld erhalten beim Laden ein leeres Array. `EventLog` für den Spieler wird nicht gelöscht.

**Tests:** `SBB-JRPG-Tests.ps1 -SelfTest` überprüft Niederlage/Depot, manuelle Wiederherstellung, Gegner-Meldungen, KI-Entscheidung und Angriffs-Balancing sowie alte Save-Versionen. Die Tests ändern ihre Anzeige nicht und löschen den Bildschirm nicht.

