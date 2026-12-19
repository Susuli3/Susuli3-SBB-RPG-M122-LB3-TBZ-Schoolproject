# SBB JRPG – PowerShell M122 Proof of Concept

**PowerShell 5.1 project files:**

| File | Responsibility |
|---|---|
| `SBB-JRPG-Main.ps1` | Starts the interactive game; handles CLI parameters and main menu. |
| `SBB-JRPG-Core.ps1` | Shared game logic: trains, wagons, combat, Depot, station joker, APIs and savefiles. |
| `SBB-JRPG-Tests.ps1` | **Only tests and demo**: loads the same game functions and checks their behaviour automatically. |

**Keep all three `.ps1` files in the same folder.** The game does not run without `SBB-JRPG-Core.ps1`. Your partner's draw.io mockup can later define its GUI.

## Unter Windows starten

Open **PowerShell** in the folder containing all three scripts:

```powershell
# First run: play completely offline (recommended for initial tests)
.\SBB-JRPG-Main.ps1 -Offline -NewGame

# Show mechanics without interactive input (writes a separate demo save)
.\SBB-JRPG-Tests.ps1 -Demo

# Run logical self-checks in the SEPARATE test script (temporary test save)
.\SBB-JRPG-Tests.ps1 -SelfTest

# Optional shorthand for exactly the same self-tests
.\SBB-JRPG-Tests.ps1

# Attempt Swiss public timetable lookup; falls back to offline route
.\SBB-JRPG-Main.ps1 -NewGame -From 'Zürich HB' -To 'Bern'

# Load your existing saved game (default: SBB-JRPG-save.json)
.\SBB-JRPG-Main.ps1 -Offline

# Test a specific procedural enemy composition
.\SBB-JRPG-Main.ps1 -Offline -NewGame -EnemyFormation 'First,Second,Restaurant'
```

If Windows' execution policy blocks local scripts, run the script from a separate PowerShell process with a **process-only** override (does not permanently change policy):

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\SBB-JRPG-Main.ps1 -Offline
```

Do not use `-NewGame` if you wish to retain an existing save at the same `-SavePath`.

## Test-Checkliste

1. Open the **Depot**. Start with CHF 120. Purchase `[6]` Station-Joker for CHF 50. Optionally buy `[5]` compliance upgrade or `[9]`/`[A]` passenger-group items.
2. Start a battle from the main menu. Normal attacks `[1]` reduce HP without reducing the passenger-derived ATK statistic.
3. Use inspector `[3]`. Ticket checks use a game-generated **invalid-ticket count per wagon**, then have a chance of *no effect*, a fine, passenger ejection, or both. Ejection reduces passenger count, HP and attack; fines may give a temporary attack penalty.
4. Use shunting attack `[2]` to attempt to derail an **enemy** wagon. Active wagons confer effects; derailed wagons do not. The enemy AI can also derail your wagons.
5. A restaurant wagon produces food on each of your turns, unless derailed. Eating `[4]` heals HP, without magically creating new passengers.
6. When at a stage labelled as a **Bahnhof**, use Joker `[5]`: `[P]` refill 12 passengers, `[E]` refill energy, or `[R]` reattach a derailed wagon. You must activate `[R]` **twice** with at least one other action between activations. On open track, the station is unavailable.
7. In the Depot, buy `[4]` single-deck → double-deck evolution or `[7]` S-Bahn → InterRegio → InterCity class evolution. Upgrades persist in JSON saves.
8. Buy special passenger-group items in the Depot, then use battle `[9]` to board groups into appropriate wagons. Capacity above 100% is allowed up to 125% and causes an overcrowding penalty.
9. Win all three track-stage battles to see a victory ending; losing yields a defeat ending. Battles can be resumed from the auto-save.

## Technical scope and confirmed distinctions

- **Passengers** provide HP and ATK through wagon-class multipliers. HP damage **does not** directly change attack. Ejecting passengers can reduce **both**. Passenger classes are aggregated, not simulated individually.
- **Wagons** are train equipment, and class type changes stats. The Restaurant generates food. Derailment suppresses **all wagon effects** and reattachment restores them; derailments are not permanent across battles.
- **Ticket inspector** is a **personnel item/ability**, not a carriage. Invalid tickets are tracked as aggregate per-wagon counters (not real records or individual passenger objects). Checks are chance-based and deliberately modest. Compliance upgrades reduce invalid-ticket counts and detection odds.
- **Depot** is the permanent base/shop. **Station** is a track-dependent unlockable ability **inside combat** consuming a turn; consecutive station turns are blocked.
- **Energy** is an abstract optional fuel analogue (SBB electric trains don't generally need diesel). Real fuel categories are not simulated.
- **Enemies** are generated from the route's train category by default; their wagon order comes from a fictional template. You can override it with `-EnemyFormation`.

## APIs – what is really implemented?

| Source | Current status |
|---|---|
| [Swiss Transport API](https://transport.opendata.ch/docs.html) | **Implemented**: fetch connection, train category, station names, coarse occupancy indicator and departure delay; falls back to offline route on errors. Fetched once per new route. |
| [Train Formation Service v2](https://opentransportdata.swiss/en/cookbook/realtime-prediction-cookbook/formationsdaten/) | **Experimental adapter**: requires a token **and a genuine train number**. Parses only confidently recognisable class/restaurant labels; otherwise uses fictional enemy formations. The public timetable API's `journey.number` may be a line number and is **not automatically passed** as a train number. |
| [GTFS-RT Service Alerts](https://opentransportdata.swiss/en/cookbook/event-cookbook/gtfs-sa/) | **Not yet connected**: construction in the offline example is deliberately **simulated**, not falsely labelled as a live alert. Official feed needs authentication and route-aware matching. |
| Occupancy forecast | Public `capacity1st/2nd` levels are **coarse** and sometimes missing. These are **not exact passenger counts**. Player/enemy passenger counts are generated in the game. |

Optional formation service parameters (requires a legitimate train number and access token):

```powershell
.\SBB-JRPG-Main.ps1 -NewGame -FormationKey 'YOUR_TOKEN' -FormationTrainNumber '2806' -FormationEVU 'SBBP'
```

The token is **not saved in the game JSON**. Avoid sharing tokens or embedding them in source control; environment variable `$env:ODP_API_KEY` is also supported. The formation endpoint accepts current operating dates; it may have no data for a specific number, or fields needed to identify classes may be unavailable.

## Bekannte Grenzen des Prototyps

- No GUI yet; no live multiplayer (enemy AI only). No pathfinding, full timetable simulation, or animations.
- Timetable stops are simplified into **three** stages for a short demo. Intermediate geography is not simulated.
- Live alert/construction matching is not yet implemented, and the automatic formation mapping is deliberately conservative.
- Combat values, item prices, probabilities, station costs, passenger numbers, leveling and progression are **placeholder balancing**. The API does not supply fantasy RPG values or ticket validity.
- Starting inspector is already equipped to allow quick testing. On another version, personnel can be purchased or assigned explicitly.
- The original monolithic script passed its built-in self-test on the user's Windows PC. This split version has been statically inspected, but the refactored files have not been run in a PowerShell interpreter here. **Run `SBB-JRPG-Tests.ps1 -SelfTest` on Windows to verify the split.**

## Nächster Schritt im Team

Use the draw.io mockup to define the major screens (main menu, Depot, battle, wagon selection, station submenu), then keep the underlying train/battle state separate from the future GUI. The game functions are already extracted into `SBB-JRPG-Core.ps1`, ready to reuse for a future GUI.

## Warum drei getrennte Dateien?

- **Read gameplay entry:** open `SBB-JRPG-Main.ps1` for launch and menus; the functions live in `SBB-JRPG-Core.ps1`.
- **Read tests:** open `SBB-JRPG-Tests.ps1` for `Assert-True`, `Run-SelfTest`, and `Run-Demo`.
- **Maintain one set of game rules:** both game and tests dot-source the same core; tests do not contain a second implementation of combat.
- **Test save isolation:** automated checks use `SBB-JRPG-selftest.json` and delete it after success. Demo uses `SBB-JRPG-demo.json`. Neither uses `SBB-JRPG-save.json` unless you deliberately override `-SavePath`.

The self-test switch is supported by the separate test script: run `SBB-JRPG-Tests.ps1 -SelfTest` (or simply `SBB-JRPG-Tests.ps1`). Run `SBB-JRPG-Tests.ps1 -Demo` for the demonstration. The game launcher is dedicated to gameplay.

## Konsolendarstellung und Zeichencodierung

- Hauptmenü, Depot, Kampfaktionen und Bahnhof-Joker sind jetzt als **getrennte, untereinander stehende Menüpunkte** dargestellt; Zugwerte und Wagen stehen in eigenen Abschnitten.
- Deutsche Bildschirmausgaben verwenden **ä, ö, ü** statt `ae`, `oe`, `ue` (Schweizer Schreibweise ohne `ß`). Technische Bezeichner und Spielstand-Feldnamen bleiben unverändert.
- Alle `.ps1`-Dateien sind **UTF-8 mit BOM**, damit die Umlaute auch in **Windows PowerShell 5.1** korrekt interpretiert werden. Die Konsole sollte eine Schriftart mit Umlaut-Unterstützung verwenden.
- Diese Überarbeitung ändert die Darstellung und Formulierungen, **nicht** die Kampfregeln, Testbedingungen oder die CLI-Parameter (`-SelfTest`, `-Demo`, `-Offline` usw.).


## UX-Update

- Autosave nach Änderungen und Kämpfen, mit rotierenden Backups im Ordner `backups`.
- Savefile-Auswahl beim Start (wenn kein `-SavePath` übergeben wird).
- Bahnhof/Depot/Battle-Ansichten räumen den Bildschirm beim Wechsel auf.
- `SBB-JRPG-Tests.ps1 -SelfTest` bleibt gültig.

- Die Tests und die Demo löschen **nicht** die Konsole. Bildschirmwechsel werden ausschliesslich in der spielbaren CLI verwendet.
