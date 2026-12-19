# SBB JRPG v1.9 – Bedienbarkeit und verlässliche Belohnungen

Rundenbasiertes Zug-JRPG für **Windows PowerShell 5.1**. Die CLI bleibt die
vollständige Benutzeroberfläche; WPF und Weltkarte sind **noch nicht eingebaut**.

## Schnellstart

Die ZIP in einen eigenen Ordner entpacken. Windows PowerShell 5.1 im Ordner
`SBB-JRPG` öffnen:
Der Start und die Selbsttests stellen die Windows-Konsolencodepage mit `chcp.com 65001` auf UTF-8 um.

```powershell
.\SBB-JRPG-Main.ps1
.\SBB-JRPG-Main.ps1 -Offline -NewGame
.\SBB-JRPG-Tests.ps1 -SelfTest
.\SBB-JRPG-Tests.ps1 -Demo
```

Ein expliziter Pfad startet direkt mit diesem Spielstand:

```powershell
.\SBB-JRPG-Main.ps1 -Offline -SavePath '.\saves\Test.json'
```

Das Spiel beginnt im **Hauptmenü** (Spiel starten, Einstellungen, Spiel
beenden). Danach werden Spielstände geladen, neu erstellt oder nach einer
Bestätigung gelöscht. Nach dem Laden befindet sich der Spieler **im Depot**.

## Depot und Builder

- **Zug-Builder:** Aktive Wagen ansehen, gekaufte Wagen montieren, Wagen wieder
  im Bestand abstellen und die Formation von vorne nach hinten umordnen.
  Mindestens ein Personenwagen (1./2. Klasse) muss angehängt bleiben.
- **Shop:** Gekaufte Wagen erscheinen zunächst im **Wagenbestand** und müssen
  im Builder montiert werden. Bestehende Upgrades und Personen-Items bleiben.
- **Service:** Vier kostenlose Aktionen: Komplettservice, alle Wagen
  reparieren, Passagiere auffüllen oder Energie auffüllen. Die reparierten
  Wagen behalten die bestehende Montageposition.
- **Zugstatus und Inventar:** Separate Depot-Untermenüs, ohne Shopzwang.
- **Fahrten und Kämpfe:** Aktuelle Route spielen, eine neue Fahrt via
  API-first/Offline-Fallback laden oder die Offline-Teststrecke wählen.
  Mit [4] lassen sich die gespeicherten Halte ansehen. Eine grafische
  Weltkarte folgt in einer späteren Version.

In allen Depot-Unterseiten bleibt eine Übersicht des aktiven Zuges sichtbar.
Die Ausgangsmenüs führen ins Depot zurück. Zum Titelbildschirm gelangt man
normalerweise über die Depotoption „Zurück zum Hauptmenü“.

## Kampf, Belohnungen und Spielpause

- Nach einem Sieg erhält der Spieler weiterhin **CHF 35, 25 XP und einen Sieg**.
  Die **Ergebnisansicht bleibt bis ENTER geöffnet** und zeigt auch den aktuellen
  Kontostand, die gesamte XP-Zahl und die Spielerstufe.
- Der Depot-Hub zeigt die kumulierten XP und die Schwelle zur nächsten Stufe.
  Die Belohnung steht zusätzlich in „LETZTE MELDUNGEN“.
- Kaufmeldungen und Hinweise bei zu wenig Geld bleiben im Shop bis ENTER
  lesbar, statt beim nächsten Neuzeichnen zu verschwinden.
- Im Kampf bedeutet **[9] „Kampf speichern und zum Hauptmenü“**:
  Der aktuelle Gegner, die Wagengesundheit, die Kampfrunde und der
  Halte-Countdown bleiben gespeichert. Beim Laden geht der Kampf weiter.
- **[0] „Rückzug“** gibt den Kampf dagegen weiterhin ohne Belohnung auf.
- Die normale Offline-Fahrt, Formation-API und der Bahnhof-Joker bleiben wie
  in v1.8.3. Für WPF und Weltkarte gibt es weiterhin keine Implementierung.


## Wagen-HP und Entgleisung

Jeder Wagen besitzt eigene HP. Normale Angriffe treffen **von vorne nach
hinten**, bis ein Wagen 0 HP erreicht. Dann entgleist er und verliert seine
passiven Wirkungen. Der nächste Treffer trifft den nächsten aktiven Wagen.
Die Reihenfolge im Builder bestimmt also die Trefferreihenfolge.

- Normale Treffer verändern die Passagierzahl nicht; der Angriff bleibt
  deshalb bis zur Entgleisung unverändert.
- Fahrgastentfernung beeinflusst weiterhin HP-Maximum **und** Angriff.
- Das Restaurant hat 20 eigene Wagen-HP, auch ohne Passagiere.
- Das bisherige Rangiermanöver kann einen Wagen weiterhin gezielt entgleisen
  lassen. Es kostet 2 Energie und hat die bisherige 60%-Chance.
- Der Bahnhof-Joker hängt einen entgleisten Wagen nach zwei
  **nicht aufeinanderfolgenden** Nutzungen wieder an, dann mit halben HP.
- Am Kampfende werden provisorische Entgleisungen wie bisher zurückgesetzt.
  Nach einer Niederlage benötigt der Zug weiter den kostenlosen Depot-Service.
- Heilung wirkt auf aktive Wagen, nicht auf bereits entgleiste Wagen.

Die Anzeige zeigt weiterhin die alten beschrifteten Wagenzeilen mit
**dynamischer Ausrichtung**, ergänzt um eine separate Wagen-HP-Zeile.
Es gibt keine neue tabellarische Oberfläche und **keine Emojis im Spiel**.

## Spielstände und API

Das JSON-Schema bleibt `Version = 1`. Alte v1.6.x-Saves werden beim Laden
um `OwnedWagons` und individuelle Wagen-HP ergänzt. Alte montierte Wagen
bleiben montiert; ihre damalige HP-Proportion wird auf die neue Gesamt-HP
übertragen. Bestehende Backups werden nicht absichtlich überschrieben.
Die drei rotierenden Backups und die atomare Save-Ersetzung bleiben.

Der Fahrplan-Adapter speichert jetzt alle erkennbaren Zwischenhalte in einem
Snapshot. Die neue Fahrt ist ein durchgehender Kampf mit Stations-Countdown.
Die klassische Offline-Teststrecke bleibt mit drei Etappen vorhanden. Die bestehende Auslastungsstufe `capacity2nd` beschreibt eine grobe
Belegungsprognose, nicht die Zahl der Sitzplaetze. Der Spielwert bleibt eine
Abstraktion. WPF und Weltkarte werden später entwickelt.

## Verzeichnisaufbau

```text
SBB-JRPG/
├── SBB-JRPG-Main.ps1
├── SBB-JRPG-Tests.ps1
├── SBB-JRPG-Core-Modules-Router.ps1
├── Module/
│   ├── Zug/              Wagen.ps1, Gesundheit.ps1, Werte.ps1, Daten/
│   ├── Depot/            DepotHub.ps1, DepotMenue.ps1, DepotService.ps1
│   ├── Anzeige/          Raster, Zuganzeigen, Meldungen
│   ├── Speicher/         JSON-Saves, Migration, Backups
│   ├── Strecke/          FahrplanAPI.ps1, Halteplan.ps1, Zugformationen.ps1
│   └── Kampf/            Regeln/HaltEreignisse.ps1 und Ablauf/
├── Tests/                Regression.ps1, BuilderUndGesundheit.ps1,
│                         HalteplanUndFormation.ps1, SpielablaufUndBelohnungen.ps1
├── README.md
├── CODE-GUIDE.md
├── CHANGELOG.md
└── Versions/             Historische Versionsdokumente
```

Alle sieben Module verwenden weiterhin gleichnamige `.psd1`-Manifeste und
`.psm1`-Eintrittspunkte. `Daten/*.psd1` enthalten reine Spieldefinitionen.

## Sicherheit und Tests

Teste v1.9 zunächst in einem separaten Verzeichnis und **kopiere deine
`/saves` und `/saves/backups` erst nach einem erfolgreichen Selbsttest**.
Die Tests benötigen keinen Netzwerkzugriff. Das ZIP ist nicht signiert.

**Wichtig:** Die Generierung dieser Version erfolgte ohne Ausführung unter
Windows PowerShell 5.1. Die Selbsttests und ein manueller Durchlauf auf dem
Zielrechner sind notwendig. Bei Problemen die bisherige v1.8.3-Kopie behalten.

## Fahrplan, Ankunft und Gegnerformation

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




## Aktualisierung v1.8.2

Bei Stufe 1 greifen Gegner mit 55 % ihrer gewohnten Angriffskraft an.
Mit jeder Spielerstufe steigt der Anteil um zehn Prozentpunkte, ab Stufe 6
auf 100 %. Das gilt nur fuer normale Gegnerangriffe; Spielerangriffe bleiben
unveraendert. Der Launcher und die Tests verwenden dieselbe UTF-8-Konfiguration
(`SBB-JRPG-KonsolenEncoding.ps1`, `chcp.com 65001`).

## Änderungen in v1.9

Der Schwerpunkt liegt auf sichtbaren Kampfergebnissen, einem echten
Speichern-und-Verlassen im Kampf, verständlicherer Eingaberückmeldung und
zusätzlichen automatisierten Regressionstests. Details stehen in
`Versions/AENDERUNGEN-v1.9.md` und im `CHANGELOG.md`.
