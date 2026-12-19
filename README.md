# SBB JRPG v0.18 – Pixel-CUI und Spielverständnis


**Voraussetzung:** PowerShell 7.6 LTS (`pwsh`), nicht `powershell.exe` (5.1).
Diese Ausgabe enthaelt den gesamten spielbaren CUI-Stand aus v0.11 sowie die
7.6-Migration. Windows, Linux und macOS sind als CUI-Ziele vorgesehen;
vorbehaltlich nativer Abnahmetests auf jedem Betriebssystem.

## Erste Schritte

Unter Windows kann `SBB-JRPG-Main.ps1` direkt aus Windows PowerShell 5.1
oder PowerShell 7 gestartet werden. Der Einstieg wechselt bei Bedarf automatisch
in eine vorhandene PowerShell 7.6 oder neuer. Dasselbe gilt fuer die Tests;
alle angegebenen Spiel-/Testparameter werden weitergegeben. Es werden weder
PowerShell installiert noch die Execution Policy geaendert.

Im Projektordner gibt es nur zwei PowerShell-Einstiege: `SBB-JRPG-Main.ps1`
für das Spiel und `SBB-JRPG-Tests.ps1` für Tests und Demo. Interne Startlogik
liegt unter `Module/System/`. Ein separater CMD-Starter ist nicht mehr nötig.

In einer geöffneten PowerShell im Projektordner genügt unter Windows:

```powershell
.\SBB-JRPG-Main.ps1
.\SBB-JRPG-Tests.ps1 -Demo
```

Direkter Aufruf mit PowerShell 7 (auch Linux/macOS):

```powershell
pwsh -NoProfile -File ./SBB-JRPG-Main.ps1 -Offline
pwsh -NoProfile -File ./SBB-JRPG-Tests.ps1 -SelfTest
pwsh -NoProfile -File ./SBB-JRPG-Tests.ps1 -Demo
```

Linux/macOS: `pwsh -NoProfile -File ./SBB-JRPG-Main.ps1 -Offline`.
Die CUI bleibt textbasiert, ohne GUI-Pflicht. Beim ersten Start ein neues Save anlegen.

## Struktur und Kompatibilitaet

- `.ps1`/`.psm1`: Spiellogik und CUI, `.psd1`: Modulmanifeste, `.json`: statische Definitionen und Spielstaende,
  `.md`: Handbuch und Dokumentation.
- `*.schema.json` validieren statische JSON-Tabellen schon beim Modulimport.
- Bestehende Spielstaende behalten `Version = 1`; vor Migration bitte die
  eigenen Dateien und Backups separat sichern.
- JSON-Definitionen sind die einzige Quelle fuer Wagen, Zugtypen, historische
  Passagiergruppen, Depot-Upgrades, Wirtschaft, Offline-Strecken und Gegnerformationen. Keine doppelten PSD1-Tabellen.
- `SBB_JRPG_ANIMATIONS=0` deaktiviert Animationen, `NO_COLOR=1` Farben.
- `-Demo` und `-SelfTest` laufen ohne Online-API; reale Laufzeitpruefungen
  muessen auf einem System mit PowerShell 7.6 ausgefuehrt werden.
- Der Build enthaelt keine Python-Dateien.

**Hinweis:** Die Anleitung unten beschreibt die Gameplay-/Menuefunktionen
von v0.11. Fuer den Einstieg und die PowerShell-Version gilt der Abschnitt oben.

---

# SBB JRPG v0.11 - Einfachere CUI, Einstieg und aktualisierte Demo

Historischer v0.11-Stand (damals Windows PowerShell 5.1). Die CUI ist vollständig
spielbar; eine optionale WPF-GUI und eine grafische Weltkarte bleiben spätere
Vorhaben. Keine Internetverbindung nötig: Fahrpläne werden bei Bedarf zuerst
über die API geladen, bei Problemen kommt der Offline-Fallback.

## Starten und testen

Im entpackten Ordner `SBB-JRPG` eine PowerShell öffnen:

```powershell
.\SBB-JRPG-Main.ps1
.\SBB-JRPG-Main.ps1 -Offline -NewGame
.\SBB-JRPG-Tests.ps1 -SelfTest
.\SBB-JRPG-Tests.ps1 -Demo
```

Die aktuellen Einstiegsskripte verwenden `Module/System/Initialisierung.ps1` für UTF-8 und Modulimporte.
Die 5.1-kompatiblen Startdateien haben weiterhin UTF-8 mit BOM. Kein Code-Signing im Entwicklungs-ZIP;
bereits signierte Dateien müssen nach einer Änderung neu signiert werden.

**Wichtig:** Vor dem Wechsel einen eigenen Backup-Ordner mit den bisherigen
Spielständen erstellen. Neue Zustandsfelder (inklusive TutorialSeen) werden beim Laden ergänzt;
der JSON-Schemawert bleibt aus Kompatibilitätsgründen `Version = 1`.

## Schnelleinstieg (v0.11)

1. `SBB-JRPG-Main.ps1` starten, Spielstand erstellen.
2. Die dreistufige Kurzeinführung ansehen oder direkt überspringen.
3. Im **Depot `[1]`** eine Fahrt starten. Der nächste Schritt wird angezeigt.
4. Im Kampf zuerst **`[1]` Angriff**, **`[6]` Verteidigung** oder **`[4]` Essen** nutzen. Mit **`[A]`** öffnet sich das Untermenü für weitere Aktionen.
5. Nach dem Kampf Depot-Service **`[4]`** für kostenlose Reparatur nutzen.
6. Wagen im **Shop `[3]` -> Wagen `[1]`** kaufen und anschliessend im **Zug-Builder `[2]`** montieren.

**`[H]` zeigt kontextbezogene Hilfe** im Hauptmenü, Depot, Shop, Builder,
Fahrten und Kampf. `[0]` bedeutet zurück/abbrechen (im Kampf: Rückzug,
mit klarer Beschriftung). Änderungen an Combat, XP, Geld oder
Warenpreisen sind in dieser Version nicht beabsichtigt.

### Kategorien statt unübersichtlichem Inventar

| Begriff | Bedeutung | Wo? |
| --- | --- | --- |
| **Wagen (Ausrüstung)** | Für den Zug gekauft, zunächst im Lager | Shop -> Wagen / Zug-Builder |
| **Verbesserungen (Upgrades)** | Dauerhaft, müssen nicht eingesetzt werden | Shop -> Zug verbessern |
| **Wagenfähigkeiten** | Durch aktive 1.-/2.-Klasse-Wagen verfügbar, kein Kauf-Item | Kampf -> `[A]` |
| **Marktbeute (Verbrauch)** | Verbraucht zur Reduktion der Nachfrage | Shop -> Markt |
| **Lieferantenverträge** | Freiwillige Ziele mit zeitlich begrenztem Einkaufsbonus | Shop -> Lieferanten |

Ältere Spielstände werden weiterhin geladen. Ein Tutorial wird bei
bestehenden Spielständen nicht automatisch eingeblendet. Bei einem neuen
Spielstand kann es übersprungen werden und wird anschliessend als
abgeschlossen gespeichert.

### Animationen und Tests

**Einstellungen -> Kurze Animationen** schaltet einen einfachen
Konsolen-Puls für Gegnerzüge ein/aus (nur in geeigneten Konsolen).
Die Ausgabe basiert auf .NET-`Console`-Methoden; Eingabe-/Ausgabeumleitung
und ungeeignete Hosts überspringen die Animation automatisch.
`$env:SBB_JRPG_ANIMATIONS = '0'` deaktiviert sie auch per Umgebungsvariable.

```powershell
.\SBB-JRPG-Tests.ps1 -SelfTest   # Tests der echten PowerShell-Funktionen
.\SBB-JRPG-Tests.ps1 -Demo       # Offline-Demonstration der v0.10/v0.11-Regeln
```

`-Demo` zeigt aktuell Grundschaden, Marktpreise/Bestand, VIP und
Klassenchaos, Nachschub, Lieferantenverträge, Bossfreischaltung und
JSON-Save/Load, ohne Tastaturbedienung oder Internetzugriff. **Es testet
nicht die interaktive Menüführung, den Windows-Konsolenhost oder die WPF-GUI.**
Für die Bewertung zusätzlich die manuellen Schritte in
`Tests/MANUELLE-ABNAHME-v0.11.md` durchführen.

Ein bereits begonnener Kampf wird beim erneuten Laden unverändert
fortgesetzt (einschliesslich Gegner, Passagiere und Rundenstatus).

## Neuer Wagenkampf (v0.10)

- **1. Klasse / VIP-Sponsoring:** Ab vier eigenen 1.-Klasse-Passagieren.
  20% (aufgerundet) wechseln in eine aktive 2. Klasse mit freien Sitzplätzen.
  Die nächsten zwei eigenen Angriffe erhalten +30% auf den 2.-Klasse-Anteil.
- **2. Klasse / Klassenchaos:** Ab sechs eigenen 2.-Klasse-Passagieren und
  einem aktiven gegnerischen 1.-Klasse-Wagen. 15% der eigenen 2.-Klasse-
  Passagiere (aufgerundet) verlieren dauerhaft die Ticketgültigkeit.
  Die folgenden zwei gegnerischen Angriffe verlieren 30% ihres 1.-Klasse-Anteils.
- Beide Fähigkeiten verbrauchen einen Zug, besitzen einen dreirundigen
  Cooldown und benötigen **keine** gekauften Passagier-Items.
- **Billetkontrolle:** Pro Zug und Fahrtabschnitt nur ein Einsatz. Zufällige
  Schwarzfahrer werden zu Rundenbeginn neu bestimmt. Durch Klassenchaos
  dauerhaft ungültige Tickets bleiben zusätzlich bestehen.
- Eine erfolgreiche Kontrolle kann Personen auswerfen: deren HP und
  Angriffsbeitrag gehen verloren, bis Personen neu aufgenommen werden.
  Pro ausgeworfener Person fällt eine feste CHF-Busse an; die gesamte Busse
  wird auf **20% des aktuell verfügbaren Geldes** begrenzt.
- **Normaler Schaden** senkt nur die Wagen-HP; nicht den Angriff, solange der
  Wagen nicht entgleist. Ein Wagen bei 0 HP ist bis zum Wiederanhängen inaktiv.
- **Bahnhöfe und Depot:** Bestehende Stationaktionen und kostenloser
  Depot-Service bleiben erhalten. Es gibt keine magische Heilung durch VIPs.

Alte Schüler-/VIP-Items sind nicht mehr kaufbar. In alten Spielständen
vorhandene Exemplare werden **einmalig** mit CHF 12/15 pro Item erstattet.
Die ursprünglichen Daten bleiben aus Kompatibilitätsgründen als historische
Definitionen im Projekt.

## Shop und regionale Entwicklung

- **Marktnachfrage:** Jede gekaufte Ware wird nachgefragter, Preis +6% pro
  Nachfragepunkt (multiplikativ). Nachfrage sinkt nach je zwei Kämpfen um eins.
- **Lieferbestand:** 2. Klasse 3, 1. Klasse 2, Restaurant 1 zu Beginn;
  alle zwei abgeschlossenen Kämpfe wird wenigstens der Anfangsbestand
  wiederhergestellt. Verkaufte Lagerwagen gehen zurück ins Lieferangebot.
- **Upgrade-Preise:** Der erste Kauf behält seinen alten Basispreis.
  Weitere Stufen steigen um 30% pro Stufe **zusätzlich** zum Nachfrageaufschlag.
- **Neue kleine Upgrades:** Traktion (+5% Angriff je Stufe) und Energiereserve
  (+1 Maximalenergie je Stufe). Evolutionen schalten höhere Stufengrenzen frei.
- **Evolutionen:** S -> IR kostet CHF 180, IR -> IC CHF 360; dafür steigt
  das Maximum montierter Wagen von 5 auf 7 und 9, plus Upgradestufen.
- **Wagenverkauf:** Nicht montierte Wagen im Builder zum halben Basispreis
  (inklusive halbem Grundpreis einer vorhandenen Doppelstock-Evolution).
- **Marktbeute:** Nach jedem Sieg 12% Chance auf Marktnachschub. Nach sieben
  Fehlversuchen ist der achte Sieg garantiert erfolgreich. Der Spieler kann
  Nachfrage gezielt um 3 oder beim gesamten Shop um 1 senken.
- **Lieferantenverträge:** Drei Quest-Arten für begrenzte Rabatt- oder
  Preisgarantie-Einkäufe. Aktive Verträge und Vorteile werden gespeichert.
- **Reputation:** Gewinne und Vertragserfolge verbessern den Ruf; Niederlagen
  und ausgeworfene Schwarzfahrer senken ihn.
- **Regionalbosszüge:** Erster Boss ab Spielerstufe 2 und drei Siegen.
  Nach dem regionalen Boss sowie genug Ruf/Stufen wird der nächste
  Regionalbereich freigeschaltet. Das ist **noch keine reale Weltkarte**;
  die Regionalwahl beeinflusst die Gegner-Skalierung.

## Dynamische Kampfabrechnung

Die Abrechnung zeigt ihren Leistungsfaktor und die Teilbeiträge:
Gegnerlevel, relative Gegnerstärke (Wagen-HP und Angriff), verbleibende
Gesundheit, tatsächlich nützliche Spezialaktionen und nicht verwendete
Bahnhof-Joker-Gelegenheiten. Der Basiswert beträgt CHF 35 / 25 XP;
die Resultate sind begrenzt, damit Farming nicht explodiert.
Niederlagen sind ebenfalls dynamisch: knapp gegen Stärkere zu verlieren
ist günstiger als klar gegen Schwächere zu verlieren.

## Weitere Dokumentation

- `CODE-GUIDE.md`: Module, Funktionen, Save-Migration, Testaufbau.
- `CHANGELOG.md`: konsolidierter Änderungsverlauf.
- `Versions/`: historische Detailnotizen pro Version.

**Noch nicht implementiert:** grafische WPF-Oberfläche, Weltkarte, automatische
Live-Disruptionen, automatisch zugeordnete reale Formationsnummern. Reale
Formation bleibt eine experimentelle, optionale Quelle.

## Spielhandbuch und Sprache

[H] öffnet die Bibliothek oder den passenden Knoten im aktuellen Kontext.
Die Fahrtenansicht öffnet das Buch Fahrten und Kampf; der aktive Kampf
öffnet das Kapitel Aktiver Kampf. Depot, Shop, Zugbau, Markt und Verträge
besitzen eigene Einstiege. [0] oder ENTER geht eine Ebene zurück,
[Q] schliesst das Handbuch aus jeder Tiefe und kehrt zur ursprünglichen
Spielansicht zurück. [H] führt innerhalb des Handbuchs zum Gesamtindex.
Es werden keine Kampfzüge verbraucht und keine Spielstände verändert.

Allgemeine Spieltexte: `Sprache/de-CH/` (sieben fachlich getrennte JSON-Dateien).
Die Schlüssel bleiben identisch. Die zugehörigen Schemas werden durch -SelfTest geprüft.

- `Handbuch/Grundlagen/`, `Handbuch/FahrtenUndKampf/`, `Handbuch/DepotUndWirtschaft/`: Bücher und Kapitel als Markdown.
- `Handbuch/Gemeinsam/`: gemeinsam verwendete Kapitel, z. B. Niederlage.
- `Handbuch/Struktur.json`: Reihenfolge, Kinder-IDs, Kontextpfade und Markdown-Dateipfade.
- `Handbuch/Navigation.json`: kurze Navigationstexte, mit eigenem Schema.
- `Module/Anzeige/Handbuch/`: nur ausführbare Logik; die Inhalte liegen im Projektordner.
- `Module/Depot/Daten/Einstieg.json` und `Shop.json`: Tutorialablauf und statische Shop-Optionen.

Mehrere Bücher können dieselbe ID referenzieren, z. B. Niederlage. Der
aktuelle Pfad bestimmt die Elternansicht. Neue Knoten brauchen eine stabile ID in Struktur.json und eine Markdown-Datei mit einem `# Titel` in der ersten Zeile. Keine Zyklen oder fehlenden Verweise anlegen. Platzhalter wie `{0}` in der Sprache beibehalten. Spiel neu starten. Bei deaktivierter ANSI-Ausgabe erscheint der Markdown-Quelltext als umgebrochener Text.

Die öffentlichen Einstiege bleiben Main und Tests. Interne Menüabläufe,
Testfunktionen, Ansichten und Dateizugriffe sind in eigene Dateien getrennt.
Siehe `CODE-GUIDE.md` für die aktuelle Zuordnung.

Statische JSON-Definitionen enthalten `@Text:`-Verweise für sichtbare Namen
und Beschreibungen. Spielwerte, IDs, gespeicherte Namen, alte Protokolle,
Datenquellenkennungen und frühe Start-/Diagnosetexte bleiben unverändert.
Testausgaben sind bewusst keine Spielsprache. Die Sprachdatei ist keine
vollständige Mehrsprachigkeits-Engine.


## Darstellung
Unter Windows startet der normale interaktive Spieleinstieg nach Möglichkeit in einem eigenen Windows-Terminal-Vollbild. `-Windowed` behält die aktuelle Konsole. Direkte Aufrufe mit SavePath/API-Parametern bleiben unverändert. Das Layout nutzt die aktuelle Zeichenbreite beim nächsten Neuaufbau; Schriftgrösse und DPI steuert der Terminal-Host. Animationen sind optional.

## Native PS7-Visualisierung

Die neue Darstellung ist direkt im Spiel (`SBB-JRPG-Main.ps1`) aktiv. Keine externe Bibliothek, kein C# und kein Download. Die Farbmasken, das Theme und die Animationszeiten liegen in `Assets/`. Der Shop verwendet echte Preise und Verfügbarkeit; Käufe, Kampfrunden und Saves bleiben unverändert. `-VisualDemo` zeigt dieselben Anzeigefunktionen ohne Save.

Bei kleineren Fenstern werden dreizeilige Sprites verwendet. Bei sehr wenig Platz verwendet die Zugzeichnung Mikro-Pixelmasken. Die Breite wird bei jeder Ansicht neu gelesen. `-Windowed` behält das aktuelle Terminal; die Schriftgrösse wird weiterhin vom Terminal verwaltet. `NO_COLOR=1` deaktiviert die Farbe; Pixelumrisse und Text bleiben sichtbar. `SBB_JRPG_ANIMATIONS=0` deaktiviert Bewegung.

Native Prüfung: `./SBB-JRPG-Tests.ps1 -SelfTest`, danach `-Demo` und interaktiver Offline-Start. Siehe `Tests/TESTSTATUS-v0.17.md`.

## v0.18 – Pixel-CUI

Die spielbare Oberfläche nutzt native PowerShell-7.6-Funktionen. Titelbild, Menüflächen und Zugmasken sind farbig; drei Spritegrössen unterstützen verschiedene Fenster. Der alte Shop zeigt wieder alle acht Kaufaktionen direkt, mit M/K für Markt und Verträge. Die dreiteilige Einführung und das Handbuch wurden erweitert. Die direkte Entgleisungsaktion und die dadurch ungenutzten Energieoptionen entfallen; Schaden bei 0 Wagen-HP löst weiterhin Entgleisung aus. Die bisherigen Spielstandfelder bleiben erhalten.

Die Schriftgrösse, ANSI-Unterstützung und das tatsächliche Vollbild werden vom Terminal verwaltet. Eine Maus-GUI oder frei begehbare geografische Karte wurde nicht eingebaut.
