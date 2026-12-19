# SBB JRPG v1.7 – Depot, Zug-Builder und Wagen-HP

Rundenbasiertes Zug-JRPG für **Windows PowerShell 5.1**. Die CLI bleibt die
vollständige Benutzeroberfläche; WPF und Weltkarte sind **noch nicht eingebaut**.

## Schnellstart

Die ZIP in einen eigenen Ordner entpacken. Windows PowerShell 5.1 im Ordner
`SBB-JRPG` öffnen:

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
  Eine grafische Weltkarte folgt in einer späteren Version.

In allen Depot-Unterseiten bleibt eine Übersicht des aktiven Zuges sichtbar.
Die Ausgangsmenüs führen ins Depot zurück. Zum Titelbildschirm gelangt man
nur über die Depotoption „Zurück zum Hauptmenü“.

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

Die Routen-API, Offline-Fallback, Baustellenstufen und Gegnerformationen sind
unverändert. Die bestehende Ableitung von Auslastung aus `capacity2nd` ist
weiterhin unbestätigt. WPF und Weltkarte werden später entwickelt.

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
│   ├── Strecke/          API, Offline-Daten und Zugformationen
│   └── Kampf/            Regeln/ und Ablauf/
├── Tests/                Regression.ps1, BuilderUndGesundheit.ps1
├── README.md
├── CODE-GUIDE.md
├── CHANGELOG.md
└── Versions/             Historische Versionsdokumente
```

Alle sieben Module verwenden weiterhin gleichnamige `.psd1`-Manifeste und
`.psm1`-Eintrittspunkte. `Daten/*.psd1` enthalten reine Spieldefinitionen.

## Sicherheit und Tests

Teste v1.7 zunächst in einem separaten Verzeichnis und **kopiere deine
`/saves` und `/saves/backups` erst nach einem erfolgreichen Selbsttest**.
Die Tests benötigen keinen Netzwerkzugriff. Das ZIP ist nicht signiert.

**Wichtig:** Die Generierung dieser Version erfolgte ohne Ausführung unter
Windows PowerShell 5.1. Die Selbsttests und ein manueller Durchlauf auf dem
Zielrechner sind notwendig. Bei Problemen die bisherige v1.6.2-Kopie behalten.
