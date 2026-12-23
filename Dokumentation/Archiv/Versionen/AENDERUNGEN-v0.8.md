# SBB JRPG v0.8 – Fahrplan-Snapshots, Bahnhof-Countdown und Zugformationen

**Windows PowerShell 5.1**, komplette native Konsole, keine GUI/Weltkarte.

## Neu: Fahrt und Halte

- Bei **neuen** Fahrten versucht das Spiel zuerst die Transport-API, liest die
  Halte einer gewaehlten Zugverbindung und speichert sie als unveraenderliche
  Momentaufnahme im Spielstand. Bei fehlendem Internet wird die entsprechende
  Offline-Snapshot-Fahrt verwendet.
- Jeder Halt hat einen Spielzug-Abstand. Vier Fahrplanminuten ergeben ungefaehr
  einen Spielzug (Minimum 1, Maximum 8; bei fehlenden Zeiten 3 Zuege). Das
  ist absichtlich **keine echte Echtzeitsimulation**.
- Der Kampf beginnt beim Start der Fahrt. Nach jeder vollstaendigen
  Spieler-/Gegnerrunde sinkt der Countdown zum naechsten Halt.
- Eine Ankunft erlaubt den Bahnhof-Joker **nur in der folgenden Spielerrunde**,
  sofern er freigeschaltet wurde. Eine Nutzung verbraucht weiter einen Zug;
  das Wiederanhaengen braucht unveraendert zwei nicht aufeinanderfolgende
  Nutzungen und damit ueblicherweise zwei Halte.
- Nach dem letzten Halt kann ein begonnener Kampf weitergehen, bis ein Zug
  gewinnt oder verliert. Er endet nicht allein wegen der Uhrzeit.
- Pause und Neustart laden **dieselben Halte, denselben Gegner und denselben
  Rundencountdown** aus JSON. Keine automatische Live-Aktualisierung.
- Die vorherige klassische dreiteilige Offline-Teststrecke ist weiterhin im
  Fahrtenmenue verfuegbar. Bereits vorhandene alte Save-Strecken bleiben gueltig.

## Zugformationen

Bei vorhandener Formation-API-Berechtigung kann der Launcher mit
`-FormationKey` und einer **echten** `-FormationTrainNumber` den Wagenaufbau
abfragen. Die Wagen werden anhand der dokumentierten Felder
`number1class`, `number2class`, `numberRestaurantSpace` klassifiziert und nach
`position` sortiert (max. 5 Wagen). Unbekannte Wagen werden uebersprungen.
Gemischte Wagen werden vereinfachend nur einer Klasse zugeordnet. Fehlende
oder nicht nutzbare Formationen fuehren zur bisherigen simulierten Formation.

Die Fahrplan-Liniennummer ist nicht automatisch eine Fahrzeug-Zugnummer:
Es wird **keine unzuverlaessige Zugnummer geraten**. Ein API-Schluessel wird
niemals im Spielstand abgelegt. Die echte Formation ist deshalb weiterhin
optional, aber der Parser ist nun an der offiziellen v2-Struktur orientiert.

## Testen

```powershell
.\SBB-JRPG-Tests.ps1 -SelfTest
.\SBB-JRPG-Tests.ps1 -Demo
.\SBB-JRPG-Main.ps1 -Offline -NewGame
```

Die neuen synthetischen API-Tests benoetigen kein Internet. Vorhandene
Spielstandsordner bitte sichern; die Version wurde nicht auf einer echten
Windows-PowerShell-5.1-Installation ausgefuehrt.

---

