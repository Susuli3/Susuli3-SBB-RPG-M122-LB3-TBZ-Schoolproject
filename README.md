# SBB JRPG v0.25 – Spiel herunterladen und starten

**[Windows · ZIP](https://github.com/Susuli3/Susuli3-SBB-RPG-M122-LB3-TBZ-Schoolproject/releases/download/v0.25-pakete-3/SBB-JRPG-v0.25.zip)**  |  **[macOS und Linux · TAR.GZ](https://github.com/Susuli3/Susuli3-SBB-RPG-M122-LB3-TBZ-Schoolproject/releases/download/v0.25-pakete-3/SBB-JRPG-v0.25.tar.gz)**

[Alle Versionen](https://github.com/Susuli3/Susuli3-SBB-RPG-M122-LB3-TBZ-Schoolproject/releases) · [Installation](#voraussetzungen-und-installation) · [Sicherheit](Dokumentation/Sicherheit/Signierung.md)

Die Direktlinks gelten ab Freigabe der neuen Spielpakete für v0.25. Beide Archive enthalten dasselbe Spiel.
Entpacke eines davon vollständig in einen neuen Ordner.

Öffne im entpackten Ordner `SBB-JRPG` das Terminal. Auf Windows, macOS und Linux
startest du das Spiel mit PowerShell 7.6 oder neuer über denselben Befehl.

```powershell
pwsh -NoProfile -File ./SBB-JRPG-Main.ps1
```

**Windows** – Beim Start über «Mit PowerShell ausführen» kann die Konsole kurz erscheinen.
Sobald das Alpenfenster bereit ist, benötigt das Spiel keine zusätzliche Taskleisten-Schaltfläche.
Bereits offene Terminals und andere Sitzungen bleiben unverändert.

In der signierten Ausgabe prüft der Einstieg alle mitgelieferten Dateien automatisch und offline.
Es gibt keinen zusätzlichen EXE-Starter und keine Zertifikatsinstallation durch das Spiel.
Windows kann je nach Richtlinie eine Freigabe verlangen. Die beiden «Source code»-Archive
enthalten den Entwicklungsstand.

## Über das Spiel

Ein rundenbasiertes Eisenbahn-JRPG aus dem ICT-Modul M122 (LB3). Züge kämpfen gegen Züge; Wagen, Passagiere, Fahrplan, Handel und Fortschritt bilden das Spielsystem. Die Spiellogik und die interaktive Pixel-CUI laufen nativ in PowerShell. Das Projekt ist eine Vorabversion; v1.0 bleibt dem finalen Release vorbehalten.

## Hinweis zur Versionshistorie

Die Entwicklung dieses Projekts begann vor der Einführung der
Versionsverwaltung mit Git und GitHub. Während dieser Entwicklungsphase
wurden die jeweiligen Projektstände regelmässig als eigenständige
ZIP-Archive gesichert.

Um die bisherige Entwicklung nachvollziehbar und transparent abzubilden,
wurden die vorhandenen 78 Projektstände nachträglich in chronologischer
Reihenfolge in das Git-Repository importiert.

Dabei wurden die ursprünglichen Versionsbezeichnungen, die jeweiligen
Quellstände sowie die funktionalen und strukturellen Änderungen erhalten.
Ergänzend wurden individuelle Commit-Beschreibungen erstellt und
17 bedeutende Entwicklungsmeilensteine durch Git-Tags gekennzeichnet.

### Zeitliche Einordnung

Die Zeitstempel der nachträglich importierten Commits entsprechen dem
Zeitpunkt des Imports. Die historischen Archivdaten sind in den jeweiligen
Commit-Beschreibungen dokumentiert.

Die rekonstruierte Versionshistorie ermöglicht es, die Entwicklung vom
ursprünglichen Proof of Concept (PoC) bis zur Version v0.24 zu verfolgen,
einzelne Entwicklungsstände miteinander zu vergleichen und frühere
Architektur- und Implementierungsentscheidungen nachzuvollziehen.

### Weiterführende Entwicklung

Seit Abschluss der historischen Migration erfolgt die weitere
Versionsverwaltung direkt über Git und GitHub. Neue Commits werden
fortlaufend im Rahmen der regulären Projektentwicklung erstellt.

Die finale Veröffentlichung des Spiels ist mit Version v1.0 vorgesehen.

## Wechsel von einer früheren Ausgabe

Entpacke das Spiel in einen leeren Ordner. Übernimm bei Bedarf deinen bisherigen Ordner `saves`. Eigene railML-Dateien aus dem früheren Importordner gehören nach `Module/Strecke/Daten/Import`. Das persönliche Einstellungsprofil bleibt am bisherigen Speicherort. Beim Entpacken über eine alte Installation bleiben überzählige Ordner stehen.

## Voraussetzungen und Installation

- PowerShell 7.6 LTS oder neuer (`pwsh`), vollständiges Spielarchiv entpacken.
- Für Farben, Halbpixel und Pfeiltasten: interaktiver ConsoleHost mit ANSI/VT-Unterstützung, geeigneter Monospace-Schrift und genügend Platz. Windows Terminal empfohlen. Linux und macOS sind vorgesehen, nicht vollständig abgenommen.
- Im Terminal genügt PowerShell. Offline-Strecken sind enthalten.
- Jedes Spielarchiv unter **Releases** enthält die kompilierten Avalonia-Bibliotheken. Bei einem Git-Checkout oder Quellcode-ZIP zuerst mit dem .NET-10-SDK `./Module/System/Werkzeuge/Build-Fenster.ps1` ausführen. Windows und Linux nutzen die .NET-Laufzeit von PowerShell 7.6. Unter Linux wird ein grafischer Desktop mit X11 oder XWayland und den üblichen Systembibliotheken für Schriften und Grafik benötigt. Auf macOS wird zusätzlich die .NET-10-Laufzeit mit dem Befehl `dotnet` benötigt.
- Das Paket enthält Windows und Linux (glibc) für x64 und ARM64 sowie die macOS-Bibliotheken. Das Spiel lädt beim Start keine Grafikpakete aus dem Netz.
- Windows PowerShell 5.1 dient nur als Startbrücke zur installierten PS7.6. Keine automatische Installation und keine Änderung der Execution Policy.

## macOS – Installation und erster Start

Für das Spiel im Terminal genügt PowerShell 7.6 oder neuer. Für das Avalonia-Fenster muss macOS zusätzlich den Befehl `dotnet` mit der Laufzeit **Microsoft.NETCore.App 10.0.x** finden. Das SDK brauchst du nur für die Entwicklung.

### 1. Passendes Paket wählen

Öffne das Apple-Menü und wähle **Über diesen Mac**. Steht dort bei Chip ein Apple-Chip wie M1, M2 oder neuer, wähle **Arm64**. Bei einem Intel-Prozessor wählst du **x64**. Prüfe bei einem älteren Mac die [unterstützten macOS-Versionen](https://learn.microsoft.com/de-de/dotnet/core/install/macos).

### 2. Vorhandene Installation prüfen

Öffne die App Terminal und führe beide Befehle einzeln aus.

```sh
pwsh --version
dotnet --list-runtimes
```

Wenn PowerShell 7.6 oder neuer und eine Zeile mit `Microsoft.NETCore.App 10.0.` erscheinen, gehe direkt zu Schritt 4. Andere .NET-Versionen dürfen parallel installiert bleiben. Für die reine Terminalansicht kannst du den zweiten Befehl überspringen.

### 3. Fehlende Komponenten installieren

1. Fehlt PowerShell oder ist die Version zu alt, lade bei Microsoft das stabile [PowerShell-7.6-Paket für macOS](https://learn.microsoft.com/de-de/powershell/scripting/install/install-powershell-on-macos?view=powershell-7.6) für deinen Prozessor herunter. Öffne die Datei mit der Endung `.pkg` und folge dem Installationsassistenten.
2. Für das Grafikfenster öffne den [Download von .NET 10](https://dotnet.microsoft.com/de-de/download/dotnet/10.0). Suche bei der neuesten stabilen 10.0-Ausgabe den Abschnitt **.NET Runtime 10.0.x**. Wähle in der Zeile **macOS** unter **Installers** die passende Architektur. Die Windows-Komponente «.NET Desktop Runtime» ist dafür ungeeignet.
3. Öffne die heruntergeladene `.pkg`-Datei, folge dem Assistenten und bestätige die Installation, falls macOS danach fragt.
4. Beende Terminal mit Cmd + Q, öffne es erneut und wiederhole Schritt 2. Die letzte Zahl der 10.0-Version kann abweichen.

### 4. Spiel starten

Entpacke den Download im Finder. Öffne den Ordner mit `SBB-JRPG-Main.ps1`. Tippe im Terminal
`cd` und ein Leerzeichen, ziehe diesen Ordner ins Terminal und drücke Enter.
Lass das Terminal während des Spiels geöffnet.

```sh
pwsh -NoProfile -File ./SBB-JRPG-Main.ps1
```

Für einen Start ohne API-Anfrage ergänze `-Offline`, für das Terminal zusätzlich `-Renderer PowerShell`.
Auf dem Titelbildschirm steht **Avalonia**, wenn der Fensterstart gelungen ist.

### Wenn das Fenster ausbleibt

- **command not found** – Prüfe mit `command -v pwsh` und `command -v dotnet`, welches Programm fehlt. Öffne nach der Installation ein neues Terminal. Bei einer eigenen Installation muss der Ordner mit dem jeweiligen Programm im Suchpfad PATH stehen.
- **Nur eine andere .NET-Version sichtbar** – Installiere die 10.0-Laufzeit zusätzlich. Prüfe mit `dotnet --info` die Architektur des aktiven Hosts und vergleiche sie mit dem gewählten Paket.
- **Das Spiel öffnet sich im Terminal** – Lies den Hinweis auf dem Titelbildschirm. Prüfe, ob `Module/Anzeige/Fenster/Laufzeit/Avalonia/Alpenfenster.dll` und der Unterordner `Module/Anzeige/Fenster/Laufzeit/Avalonia/runtimes/osx/native` mit entpackt wurden. Mit der Terminalansicht kannst du weiterspielen.
- **Skript nicht gefunden** – Prüfe mit `ls ./SBB-JRPG-Main.ps1`, ob du im richtigen Ordner bist.

## Start aus dem Git-Checkout

Öffne im entpackten Projektordner PowerShell und starte `./SBB-JRPG-Main.ps1`. Automatisch versucht zuerst das Avalonia-Fenster. Unter Windows kehrt der normale Start nach dem Öffnen des Alpenfensters zurück. Eine nur für das Spiel gestartete Konsole kann sich schliessen. Ein zuvor geöffnetes Terminal bleibt benutzbar. Falls der Fensterstart scheitert, erscheint das Spiel dort mit einem Hinweis. Beende das Spiel über die Menüoption oder bestätige im Fenster mit J. Esc bricht das Schliessen ab.

Für eine Vorführung im Modul M122 startest du mit `./SBB-JRPG-Main.ps1 -Renderer PowerShell -Offline`. Für die grafische Variante im Fenster wählst du `./SBB-JRPG-Main.ps1 -Renderer Avalonia -Windowed`. Startparameter überschreiben die Profilwahl nur für diesen Aufruf.

[Vorschau des Titels](Dokumentation/Vorschau/Titel.png) · [Einstellungen](Dokumentation/Vorschau/Darstellung.png) · [Depot](Dokumentation/Vorschau/Depot.png) · [Shop](Dokumentation/Vorschau/Shop.png) · [Weltkarte](Dokumentation/Vorschau/Weltkarte.png)

## Tastatur im Grafikfenster

**F11** wechselt in jeder Ansicht zwischen Vollbild und Fenster. Mit **-Windowed** startest du im Fenster. Im Terminal übernimmt der jeweilige Terminalhost den Vollbildwechsel.

Die automatische Skalierung gibt den beiden Zügen im Kampf mehr Platz nebeneinander. Auf den Zugfenstern wandert ein Lichtreflex. Unter Bewegung schaltest du ihn mit Animationen oder Reduzierte Bewegung aus.

## Einstellungen

Wähle im Titelmenü **Einstellungen**. Mit ↑ und ↓ wechselst du die Zeile, mit ← und → den Wert. Enter und Leertaste wählen den nächsten Wert. Esc geht zurück. Das Profil speichert Änderungen direkt. Ein anderer Grafikmodus wirkt ab dem nächsten Start. Die Vorschau unter Darstellung zeigt den Zug bei ausreichender Höhe und aktiven Farben.

- **Darstellung** steuert Skalierung, Pixel, Zuggrösse, Abstände, Ausrichtung und Farben. Das Terminal behält die vom Host gesetzte Schriftgrösse. Im Grafikfenster passt sich das Raster an die Fenstergrösse an. 125 % vergrössert die Schrift und verringert die gleichzeitig sichtbaren Zeilen.
- **Bewegung** steuert Abfahrt, Tempo, Kampfanimationen und die Anzeige von HP-Änderungen. Reduzierte Bewegung pausiert Animationen und bewahrt die übrigen Werte.
- **Bedienung** ergänzt Pfeile auf Wunsch um WASD oder IJKL. Standardmässig fragt das Spiel ab CHF 100 vor einem Kauf nach. Bestätigungen für Rückzug und Spielende sind einzeln einstellbar.
- **Weltkarte** steuert Landschaft, Beschriftungen, Routenmarkierung, Zeiten, Quelle, Wartezeit und Cache. Mit Z öffnest du den Kantonszoom direkt in der Weltkarte.
- **System** steuert Sicherungen, Vorwahl des Spielstands, Speicherhinweis und Diagnose. Die Einführung lässt sich für den nächsten Depotbesuch erneut aktivieren.

[Alle 38 Einstellungen mit Werten](Dokumentation/Einstellungen.md) · [Technische Details](Dokumentation/CODE-GUIDE.html#layout)

Das Profil liegt unter `[Environment]::GetFolderPath('LocalApplicationData')` im Unterordner `SBB-JRPG` als `Einstellungen.json`. Unter Windows ist das normalerweise `%LOCALAPPDATA%\SBB-JRPG`. Die optionale Diagnose schreibt nur Zeit, Anzeige und Ereignis in `Diagnose.log`. Standardwerte zurücksetzen betrifft alle Einstellungen, deine Spielstände bleiben bestehen.

## Entwicklung – Starten und testen

```powershell
.\SBB-JRPG-Main.ps1
.\SBB-JRPG-Main.ps1 -Offline -Windowed
.\SBB-JRPG-Tests.ps1 -SelfTest
.\SBB-JRPG-Tests.ps1 -Demo
.\SBB-JRPG-Tests.ps1 -VisualDemo
```

Unter Linux/macOS: `pwsh -NoProfile -File ./SBB-JRPG-Main.ps1 -Offline`. Ohne Parameter führt Tests den Selbsttest aus; explizites `-SelfTest` ist für automatisierte Aufrufe vorgesehen. Demo und Selbsttest verwenden eigene Dateien, nicht den normalen Spielstand. `-Archive` im Teststarter öffnet die technische Bibliothek für die manuelle Abnahme (siehe Code Guide).

Mit `-VisualDemo` im Teststarter kannst du unter **Weltkarte · Fahrtverlauf ab Olten** die Kartenansicht ohne Spielstand ansehen.

## Startparameter

| Parameter | Funktion |
| --- | --- |
| `-Offline` | Fahrplan ohne Online-Abfrage |
| `-Renderer` | Automatisch, PowerShell oder Avalonia für diese Sitzung |
| `-Windowed` | Grafikfenster im Fenstermodus starten oder Windows-Terminal-Vollbild überspringen |
| `-NewGame` | Neuen Spielstand beim Öffnen anlegen; vorhandene Daten vorher sichern |
| `-From`, `-To` | Abfrageorte, standardmässig Zürich HB und Bern |
| `-SavePath` | Direkter Spielstandpfad, überspringt Titelauswahl |
| `-FormationKey` | Optionaler API-Schlüssel, Standard aus `ODP_API_KEY` |
| `-FormationTrainNumber`, `-EnemyFormation`, `-FormationEVU` | Optionale Formationskonfiguration; EVU-Standard SBBP |
| Tests `-SavePath` | Eigener Test-/Demo-Pfad; niemals einen produktiven Save angeben |

## Steuerung und Darstellung

Pfeiltasten wählen Karten, Die Leertaste wählt ihn direkt, Enter bestätigt in der Stadtansicht. Esc führt zurück oder öffnet im Kampf das Pausenmenü. Im Titel erscheint eine Sicherheitsabfrage mit Nein als Vorgabe. Home/End springt zu erster/letzter Auswahl; Bild auf/ab blättert im Handbuch. Echte Texteingaben (z. B. Spielstandname) bleiben erhalten. Nicht unterstützte Hosts verwenden die ursprüngliche textbasierte Auswahl. In der aktiven Karte erscheinen Pfeil und Doppelrahmen gleichzeitig. Bei langen Menüs zeigt das Sichtfenster vollständige Kartenreihen und die Fusszeile bleibt separat; nach Grössenänderung kann die Fusszeile bis zum nächsten Aufbau als Fallback dienen.

Die Detailgrafik nutzt zwei vertikale Farbpixel pro Terminalzelle. Die Standardgrösse bleibt 15 × 5 Zellen. Die fünf neuen Produkt-Icons belegen 8 × 4 Zellen; die Szenenbilder wurden neu gezeichnet. Grosse Züge werden bevorzugt umgebrochen. `SBB_JRPG_CLASSIC_PIXELS=1` wählt die ursprünglichen Vollblockmasken; `NO_COLOR=1` oder `SBB_JRPG_NO_COLOR=1` deaktiviert ANSI-Farben; `SBB_JRPG_ANIMATIONS=0` deaktiviert Animationen. Diese Variablen können vor dem Start in PowerShell gesetzt werden, z. B. `$env:SBB_JRPG_CLASSIC_PIXELS='1'`.

## Spielablauf

Spielstand auswählen oder anlegen. Im Depot den dreiteiligen Einstieg lesen, den Zug zusammenstellen und bei Bedarf den kostenlosen Service nutzen. Eine Fahrt starten, einen Gegner bekämpfen und mit Belohnungen die Formation verbessern. Gekaufte Wagen liegen zunächst im Bestand und werden im Builder montiert. Wagen umpositionieren zeigt die montierte Formation bei beiden Schritten; das bisherige Ziel ist vorausgewählt. Normale HP-Schäden senken den Angriff nicht direkt; Passagierverlust oder Entgleisung können dies tun. Bahnhof-Joker und Depot erlauben Wiederherstellung. Für sämtliche Details die kontextbezogene Option Spielhandbuch öffnen. Direkte Entgleisungsangriffe und Energieaktionen sind seit v0.18 entfernt.

## Neu in v0.23

- **Fahrten → Weltkarte** zeigt die Schweiz. Enter oder Z zoomt zuerst in den Kanton, dann in die Stadt. Pfeile und Tab wechseln den Bahnhof. Esc zoomt eine Ebene zurück.
- **Fahrten → Fahrtenbuch** zeigt vier zusammenhängende Briefaufträge. Der erste geht nach Olten. Das Spiel schreibt die Prämie erst beim Abschluss am Ziel gut.
- **Fahrten → Lokaler Fahrplan** liest Dateien aus `Module/Strecke/Daten/Import/`. Die fiktive Bahnpost von Zürich HB über Aarau nach Olten braucht elf Runden bis zum Ziel. Der reguläre Atlas verwendet bevorzugt die API.
- **Fahrt fortsetzen** übernimmt bei einem frühen Sieg den Countdown und ein offenes Haltefenster. Wer eine andere Verbindung bestätigt, ersetzt die laufende Reise.

Die [technische Übersicht](Dokumentation/CODE-GUIDE.html#layout) erklärt die XML-Ansichten. Das [Streckenregister](Dokumentation/Streckenregister.html) ist offline durchsuchbar.

## Auf der Weltkarte fahren

1. Öffne im Depot **Fahrt starten / Kampf fortsetzen** und wähle **Weltkarte · Strecke planen**.
2. Wähle mit Pfeiltasten oder Tab einen Startbahnhof. Die Leertaste wählt ihn direkt, Enter bestätigt in der Stadtansicht. Wähle danach das Ziel. Die goldene Linie zeigt den lokalen Vorschauweg. Bei bekanntem Standort beginnt die nächste Fahrt dort.
3. Prüfe die tatsächlichen API-Halte oder die lokale Ersatzfahrt, Dauer und Zielregion. Erst die letzte Bestätigung ersetzt und speichert die Strecke, setzt die Etappe zurück und wählt die Zielregion. Esc geht jeweils einen Schritt zurück. H öffnet die Kartenhilfe.
4. Starte im Fahrtenmenü den Kampf über **Aktuelle Strecke**. Öffne während des Kampfs mit Esc **Weltkarte · Fahrtverlauf**, um ohne Zugverbrauch den nächsten Halt zu prüfen.

20 von 39 Bahnhöfen sind anfangs offen. Wähle einen gesperrten Bahnhof an, um die Voraussetzungen zu sehen. Kleine Fenster und farblose Terminals zeigen eine Liste. Die [Kartenhilfe](Handbuch/FahrtenUndKampf/FortschrittUndBosszuege/Weltkarte.md) erklärt Freischaltungen und Halterunden.

Die Karte nutzt 39 Bahnhöfe und 56 lokale Vorschauverbindungen. In der Übersicht sind 15 Hauptbahnhöfe beschriftet, weitere Halte erscheinen als Punkte. Nach der Zielwahl fragt sie die Transport API für das gewählte Bahnhofspaar ab; ein standardmässig fünf Minuten gültiger Sitzungscache vermeidet Wiederholungsanfragen. Bei Offline-Modus oder Ausfall dient das XML-Netz als Ersatz. Echte Zwischenhalte sind im Fahrplan sichtbar, auch wenn sie nicht als Kartenmarkierungen vorliegen. Die API-Halte werden wieder mit dem früheren Zeitmassstab in Spielzüge übersetzt: ungefähr vier Fahrplanminuten pro Zug, ein bis acht Züge je Abschnitt. Haltefenster kosten eine zusätzliche Runde. Der Kampf endet durch Sieg oder Niederlage, nicht weil der Fahrplan abläuft. Alle Zoomstufen verwenden dasselbe Relief und Streckennetz. Die Spielregionen bilden keine politischen Grenzen ab.

## Karriere und Wirtschaft

Neue Spielstände starten mit CHF 0, einem vollständigen Zug und kostenlosem Depotservice. Bestehende Guthaben bleiben erhalten. Startwagen können vor dem ersten Sieg nicht verkauft werden. Die Basispreise für Wagen betragen CHF 65 (2. Klasse), 95 (1. Klasse), 110 (Restaurant); Doppelstock CHF 150 ab RE, Compliance 45, Bahnhof-Joker 100, Traktion 60. Nachfrage, Upgrade-Stufen und Verträge können den Endpreis verändern.

| Evolution | CHF | Stufe | Ruf | unterschiedliche Ziele | Regionalbosse | Wagenlimit danach |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| S → RE | 250 | 3 | 8 | 3 | 1 | 5 |
| RE → IR | 650 | 6 | 18 | 6 | 2 | 7 |
| IR → IC | 1500 | 10 | 30 | 10 | 3 | 9 |

S beginnt mit maximal vier Wagen; bestehende längere Formationen bleiben erhalten. RE öffnet den Alpenraum, IR die Ostschweiz nach den jeweiligen Boss- und Rufbedingungen. Bereits befahrene freigeschaltete Regionen bleiben zugänglich. Belohnung: regionaler Grundbetrag 28/48/72 CHF, Boss 120 CHF, neues Ziel +12 CHF, Leistungsmultiplikator und Wiederholungsabschlag (beide Richtungen zählen zusammen, mindestens 45 % des Grundfaktors). Niederlagen können Geld und Ruf kosten, jedoch keinen negativen Kontostand erzeugen. Die klassische Teststrecke gehört zu den Tests, nicht zur Karriereauswahl.

Verteidigung: nächster Angriff +80 %, nächster Treffer halbiert. Essen: 20 HP mit einer Runde Pause. VIP: +100 % auf den Zweitklasseanteil für drei Angriffe; Klassenchaos: −55 % auf den gegnerischen Erstklasseanteil für drei Angriffe; beide vier Runden Abklingzeit. Ab Runde 13 steigt der Angriffsschaden beider Züge pro Runde um 10 %, höchstens +150 %. Regional begrenzte Gegnerstärke verhindert, dass alte Strecken mit wachsendem Level unspielbar werden.

## Online und offline

Das Fahrplanmodul versucht die konfigurierte Verbindung über transport.opendata.ch; bei Fehlern oder im Offline-Modus wird eine lokale Route verwendet. Formationsdaten sind optional; die lokale Gegnerformation funktioniert ohne Schlüssel. Angezeigte Fahrplandaten sind keine Garantie für aktuelle reale Verbindungen. API-Schlüssel nicht im Code oder im Release ablegen.

## Spielstände und Sicherungen

Normale Spielstände liegen unter `saves/`, rotierende Sicherungen unter `saves/backups/` (bei Direktpfaden entsprechend neben dem Save). Drei, fünf oder zehn Sicherungen rotieren. Über die Spielstandauswahl lässt sich eine Sicherung als neue Datei kopieren. `Version = 1` bleibt erhalten; fehlende Eigenschaften alter Saves werden ergänzt. Bereits gespeicherte Kampfphasen werden fortgesetzt. Bei sehr alten, mitten in einer Runde gespeicherten Kämpfen lässt sich die schon ausgeführte Aktion nicht sicher rekonstruieren. Vor Versionswechsel den gesamten Save-Ordner separat sichern. Beim Laden werden Hauptdatei und danach bis zu zehn Sicherungen geprüft. Wenn keine lesbar ist, bricht das Laden ab, statt eine bestehende Datei zu überschreiben. Löschbestätigungen sind bewusst nicht als Ersatz für externe Sicherungen gedacht.

## Technische Orientierung

| Pfad | Zweck |
| --- | --- |
| `Module/Einstellungen/Konfiguration`, `Module/Einstellungen` | Standardwerte, Optionskatalog, JSON-Schema, Profil und Fensterstart |
| `Module/Anzeige/Fenster/Quellcode`, `Module/Anzeige/Fenster/FensterStart` | AXAML-Fenster, Raster und Ladehilfe im Quellcode |
| `Module/Anzeige/Fenster/Laufzeit` | Kompilierte Anzeige, Plattformbibliotheken und Lizenzhinweise |
| `Module/System/Werkzeuge` | Daten- und Fensterbuild, Projektprüfung und Signierung |
| `Assets/Oberflaeche` | XML-Ansichten und zugehörige XSD-Dateien im Unterordner Schemas |
| `Module/Strecke/Daten/Import` | Lokale Fahrpläne im railML-Format |
| `Module/Gemeinsam` | Ein Textkatalog, Datenleser und Versionsanzeige für alle Spielmodule |
| `Module/System` | Startbrücke, Initialisierung und Sitzungskoordination |
| `Module/Zug` | Wagen, Werte, Passagiere und HP |
| `Module/Kampf/Regeln`, `Module/Kampf/Ablauf` | Mechaniken, Phasen, Aktionsresultate und Steuerung |
| `Module/Depot`, `Module/Wirtschaft` | Builder, Shop, Markt, Verträge und Fortschritt |
| `Module/Speicher`, `Module/Strecke` | JSON-Saves, Fahrplan, Formationen und Offline-Daten |
| `Module/Strecke/Daten/Schweiz.xml`, `Schweiz.xsd` | Stationsnetz und Prüfregeln für die Weltkarte |
| `Module/Anzeige/Weltkarte`, `Assets/Karten` | Tastatur, Kartenfenster, Relief und Farben |
| `Module/Anzeige` | Native Darstellung, Navigation, Handbuch und Archiv |
| `Assets`, `Sprache`, `Handbuch` | Pixelmasken, Daten, Texte und Spielerbibliothek |
| `Dokumentation` | Technisches Handbuch, Gestaltung und Browserinteraktion |
| `Tests` | Selbsttests, Demos, Referenzdaten und Entwicklungsanleitung |
| `Dokumentation/Archiv` | Historische Versionsberichte und frühere Testprotokolle |

[Technisches Handbuch (HTML)](Dokumentation/CODE-GUIDE.html) direkt im Browser öffnen. Es arbeitet vollständig offline und enthält Kapitel, Suche, Codebeispiele und technische Erläuterungen. HTML (Inhalt), CSS (Gestaltung) und JavaScript (Interaktion) liegen als drei separat lesbare, kommentierte Dateien unter `Dokumentation/`. Für die Browseransicht alle drei Dateien zusammen lassen. Das Werkstattarchiv liest nur das XML-kompatible HTML. Suche und Hell/Dunkel benötigen JavaScript; die Kapitel sind auch ohne Skripte lesbar. [Änderungsverlauf](CHANGELOG.md) beschreibt alle belegten Entwicklungsversionen. Das Spielerhandbuch ist unabhängig davon in `Handbuch/` gespeichert.

## Qualität, Signierung und Bereitstellung

Native Selbsttests verwenden die echten Spielmodule. Mit `./SBB-JRPG-Tests.ps1 -Balance` sind 1650 feste Kampffälle reproduzierbar; `-Career` simuliert sechs Laufbahnen ab CHF 0. Beide exportieren eine CSV in den temporären Ordner, optional mit `-SimulationOutput <Pfad>`. Die Referenzergebnisse liegen in Tests/. Die Simulationen verwenden keine normalen Saves. Optionale Werkzeuge: [Entwicklungsprüfungen](Tests/ENTWICKLUNG.md). Der bisherige [Teststatus](Dokumentation/Archiv/Tests/TESTSTATUS-v0.22.md) beschreibt v0.22. Für v0.24 wurden die Anzeige und mehrere Menüs unter Linux ohne Desktop gerendert. Die native Fensterbedienung auf den drei Systemen steht noch zur Abnahme aus.

Der [Leitfaden zur Signierung](Dokumentation/Sicherheit/Signierung.md) beschreibt Einrichtung, Freigabe und Prüfung. GitHub Actions prüft Änderungen auf `main` und Pull Requests. Ein Tag wie `v0.25-pakete-3` startet den Releasebau. Die Umgebung `release` verlangt vor dem Signieren eine Freigabe. Historische Tags unter `archiv/` bleiben davon unberührt.

Die Spielarchive enthalten signierte PowerShell-Dateien und ein signiertes Dateiverzeichnis.
Mit `pwsh -NoProfile -File ./SBB-JRPG-Main.ps1 -Pruefen` prüfst du ein entpacktes Spielpaket
ohne Spielstart. Der Git-Checkout und lokale Entwicklungspakete sind unsigniert.

## Fehlerbehebung und Grenzen

- `pwsh` nicht gefunden: PowerShell 7.6 installieren und erneut starten.
- Grafik unlesbar: grössere Terminalfläche, geeignete Schrift, klassischer Pixelmodus oder NO_COLOR verwenden.
- API-Ausfall: Offline-Modus aktivieren.
- Native Selbsttests mit Fehler: Meldung und Stacktrace sichern; alte Version und Save-Backup behalten.
- Die Weltkarte folgt dem Streckennetz. Terminal und Grafikfenster zeigen dieselben Strecken und Spielstände. Das Betriebssystem kann Fenster-Schliessbefehle abfangen; nur die interne Esc-Bestätigung wird vom Spiel kontrolliert.

## Mitwirkende

Martim Lopes Mena und eigentlich Loris Mariotti – ICT M122 LB3. Technische Umsetzung und Projektentwicklung mit KI-Unterstützung; die native Abnahme und schulische Verantwortung verbleiben beim Projektteam.


## Neu bauen

Zum Spielen genügen das entpackte Paket und die oben beschriebenen Laufzeiten. Für den Git-Checkout oder nach Änderungen an der Fensteransicht brauchst du das .NET-10-SDK und beim ersten Build eine Verbindung zu NuGet. Starte im Projektordner `./Module/System/Werkzeuge/Build-Fenster.ps1`. Die kompilierte Ausgabe liegt in `Module/Anzeige/Fenster/Laufzeit/Avalonia`. `./Module/System/Werkzeuge/Build-Daten.ps1` prüft die PowerShell-Syntax, lädt die Module, liest den Atlas und erzeugt die Einstellungsreferenz sowie das HTML-Streckenregister. Der Datenbuild benötigt kein SDK.
