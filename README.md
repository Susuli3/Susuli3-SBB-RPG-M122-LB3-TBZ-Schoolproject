# SBB JRPG v0.23 – Kantonsatlas und Bahnpost

Ein rundenbasiertes Eisenbahn-JRPG aus dem ICT-Modul M122 (LB3). Züge kämpfen gegen Züge; Wagen, Passagiere, Fahrplan, Handel und Fortschritt bilden das Spielsystem. Die Spiellogik und die interaktive Pixel-CUI laufen nativ in PowerShell. Das Projekt ist eine Vorabversion; v1.0 bleibt dem finalen Release vorbehalten.

## Voraussetzungen und Installation

- PowerShell 7.6 LTS oder neuer (`pwsh`), vollständigen ZIP-Inhalt entpacken.
- Für Farben, Halbpixel und Pfeiltasten: interaktiver ConsoleHost mit ANSI/VT-Unterstützung, geeigneter Monospace-Schrift und genügend Platz. Windows Terminal empfohlen. Linux und macOS sind vorgesehen, nicht vollständig abgenommen.
- Keine zusätzlichen Laufzeitbibliotheken, kein Python, kein C# und kein Webserver. Internet ist optional; Offline-Strecken sind enthalten.
- Windows PowerShell 5.1 dient nur als Startbrücke zur installierten PS7.6. Keine automatische Installation und keine Änderung der Execution Policy.

## Starten und testen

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
| `-Windowed` | Automatischen Windows-Terminal-Vollbildstart überspringen |
| `-NewGame` | Neuen Spielstand beim Öffnen anlegen; vorhandene Daten vorher sichern |
| `-From`, `-To` | Abfrageorte, standardmässig Zürich HB und Bern |
| `-SavePath` | Direkter Spielstandpfad, überspringt Titelauswahl |
| `-FormationKey` | Optionaler API-Schlüssel, Standard aus `ODP_API_KEY` |
| `-FormationTrainNumber`, `-EnemyFormation`, `-FormationEVU` | Optionale Formationskonfiguration; EVU-Standard SBBP |
| Tests `-SavePath` | Eigener Test-/Demo-Pfad; niemals einen produktiven Save angeben |

## Steuerung und Darstellung

Pfeiltasten wählen Karten, Enter oder Leertaste bestätigt. Esc führt zurück oder öffnet im Kampf das Pausenmenü. Im Titel erscheint eine Sicherheitsabfrage mit Nein als Vorgabe. Home/End springt zu erster/letzter Auswahl; Bild auf/ab blättert im Handbuch. Echte Texteingaben (z. B. Spielstandname) bleiben erhalten. Nicht unterstützte Hosts verwenden die ursprüngliche textbasierte Auswahl. In der aktiven Karte erscheinen Pfeil und Doppelrahmen gleichzeitig. Bei langen Menüs zeigt das Sichtfenster vollständige Kartenreihen und die Fusszeile bleibt separat; nach Grössenänderung kann die Fusszeile bis zum nächsten Aufbau als Fallback dienen.

Die Detailgrafik nutzt zwei vertikale Farbpixel pro Terminalzelle. Die Standardgrösse bleibt 15 × 5 Zellen. Die fünf neuen Produkt-Icons belegen 8 × 4 Zellen; die Szenenbilder wurden neu gezeichnet. Grosse Züge werden bevorzugt umgebrochen. `SBB_JRPG_CLASSIC_PIXELS=1` wählt die ursprünglichen Vollblockmasken; `NO_COLOR=1` oder `SBB_JRPG_NO_COLOR=1` deaktiviert ANSI-Farben; `SBB_JRPG_ANIMATIONS=0` deaktiviert Animationen. Diese Variablen können vor dem Start in PowerShell gesetzt werden, z. B. `$env:SBB_JRPG_CLASSIC_PIXELS='1'`.

## Spielablauf

Spielstand auswählen oder anlegen. Im Depot den dreiteiligen Einstieg lesen, den Zug zusammenstellen und bei Bedarf den kostenlosen Service nutzen. Eine Fahrt starten, einen Gegner bekämpfen und mit Belohnungen die Formation verbessern. Gekaufte Wagen liegen zunächst im Bestand und werden im Builder montiert. Wagen umpositionieren zeigt die montierte Formation bei beiden Schritten; das bisherige Ziel ist vorausgewählt. Normale HP-Schäden senken den Angriff nicht direkt; Passagierverlust oder Entgleisung können dies tun. Bahnhof-Joker und Depot erlauben Wiederherstellung. Für sämtliche Details die kontextbezogene Option Spielhandbuch öffnen. Direkte Entgleisungsangriffe und Energieaktionen sind seit v0.18 entfernt.

## Neu in v0.23

- **Fahrten → Kantonsatlas** öffnet 26 Kantone und 39 Bahnhöfe. Oben und unten wählen, rechts oder Enter vergrössert den Ausschnitt, links oder Esc geht eine Ebene zurück. Die Übersicht mit 15 Halten bleibt verfügbar.
- **Fahrten → Fahrtenbuch** zeigt vier zusammenhängende Briefaufträge. Der erste geht nach Olten. Das Spiel schreibt die Prämie erst beim Abschluss am Ziel gut.
- **Fahrten → Lokaler Fahrplan** liest Dateien aus `Daten/Import/`. Die fiktive Bahnpost von Zürich HB über Aarau nach Olten braucht elf Runden bis zum Ziel. Der reguläre Atlas verwendet bevorzugt die API.
- **Fahrt fortsetzen** übernimmt bei einem frühen Sieg den Countdown und ein offenes Haltefenster. Wer eine andere Verbindung bestätigt, ersetzt die laufende Reise.

Die [technische Übersicht](Dokumentation/CODE-GUIDE.html#layout) erklärt die XML-Ansichten. Das [Streckenregister](Dokumentation/Streckenregister.html) ist offline durchsuchbar. [Optionale Desktopfenster](Werkzeuge/Netzfenster/README.md) zeigen das lokale Netz ausserhalb des Spiels. Für Avalonia sind zusätzliche Pakete nötig.

## Auf der Weltkarte fahren

1. Öffne im Depot **Fahrt starten / Kampf fortsetzen** und wähle **Weltkarte · Strecke planen**.
2. Wähle mit Pfeiltasten oder Tab einen Startbahnhof. Enter oder Leertaste bestätigt. Wähle danach das Ziel. Die goldene Linie zeigt den lokalen Vorschauweg. Bei bekanntem Standort beginnt die nächste Fahrt dort.
3. Prüfe die tatsächlichen API-Halte oder die lokale Ersatzfahrt, Dauer und Zielregion. Erst die letzte Bestätigung ersetzt und speichert die Strecke, setzt die Etappe zurück und wählt die Zielregion. Esc geht jeweils einen Schritt zurück. H öffnet die Kartenhilfe.
4. Starte im Fahrtenmenü den Kampf über **Aktuelle Strecke**. Öffne während des Kampfs mit Esc **Weltkarte · Fahrtverlauf**, um ohne Zugverbrauch den nächsten Halt zu prüfen.

Acht von 15 Bahnhöfen sind anfangs offen. Wähle einen gesperrten Bahnhof an, um die Voraussetzungen zu sehen. Kleine Fenster und farblose Terminals zeigen eine Liste. Die [Kartenhilfe](Handbuch/FahrtenUndKampf/FortschrittUndBosszuege/Weltkarte.md) erklärt Freischaltungen und Halterunden.

Die Karte nutzt 15 Bahnhöfe und 19 lokale Vorschauverbindungen. Nach der Zielwahl fragt sie die Transport API für das gewählte Bahnhofspaar ab; ein fünf Minuten gültiger Sitzungscache vermeidet Wiederholungsanfragen. Bei Offline-Modus oder Ausfall dient das XML-Netz als Ersatz. Echte Zwischenhalte sind im Fahrplan sichtbar, auch wenn sie nicht als Kartenmarkierungen vorliegen. Die API-Halte werden wieder mit dem früheren Zeitmassstab in Spielzüge übersetzt: ungefähr vier Fahrplanminuten pro Zug, ein bis acht Züge je Abschnitt. Haltefenster kosten eine zusätzliche Runde. Der Kampf endet durch Sieg oder Niederlage, nicht weil der Fahrplan abläuft. Der Kantonsatlas vergrössert Ausschnitte desselben schematischen Reliefs. Die Spielregionen bilden keine politischen Grenzen ab.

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

Normale Spielstände liegen unter `saves/`, rotierende Sicherungen unter `saves/backups/` (bei Direktpfaden entsprechend neben dem Save). Drei Sicherungen werden verwaltet. `Version = 1` bleibt erhalten; fehlende Eigenschaften alter Saves werden ergänzt. Bereits gespeicherte Kampfphasen werden fortgesetzt. Bei sehr alten, mitten in einer Runde gespeicherten Kämpfen lässt sich die schon ausgeführte Aktion nicht sicher rekonstruieren. Vor Versionswechsel den gesamten Save-Ordner separat sichern. Beim Laden werden Hauptdatei und danach bis zu drei Sicherungen geprüft. Wenn keine lesbar ist, bricht das Laden ab, statt eine bestehende Datei zu überschreiben. Löschbestätigungen sind bewusst nicht als Ersatz für externe Sicherungen gedacht.

## Technische Orientierung

| Pfad | Zweck |
| --- | --- |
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
| `Tests`, `Versions` | Selbsttests, Demos, historische Berichte |

[Technisches Handbuch (HTML)](Dokumentation/CODE-GUIDE.html) direkt im Browser öffnen. Es arbeitet vollständig offline und enthält Kapitel, Suche, Codebeispiele und technische Erläuterungen. HTML (Inhalt), CSS (Gestaltung) und JavaScript (Interaktion) liegen als drei separat lesbare, kommentierte Dateien unter `Dokumentation/`. Für die Browseransicht alle drei Dateien zusammen lassen. Das Werkstattarchiv liest nur das XML-kompatible HTML. Suche und Hell/Dunkel benötigen JavaScript; die Kapitel sind auch ohne Skripte lesbar. [Änderungsverlauf](CHANGELOG.md) beschreibt alle belegten Entwicklungsversionen. Das Spielerhandbuch ist unabhängig davon in `Handbuch/` gespeichert.

## Qualität, Signierung und Bereitstellung

Native Selbsttests verwenden die echten Spielmodule. Mit `./SBB-JRPG-Tests.ps1 -Balance` sind 1650 feste Kampffälle reproduzierbar; `-Career` simuliert sechs Laufbahnen ab CHF 0. Beide exportieren eine CSV in den temporären Ordner, optional mit `-SimulationOutput <Pfad>`. Die Referenzergebnisse liegen in Tests/. Die Simulationen verwenden keine normalen Saves. Optionale Werkzeuge: [Entwicklungsprüfungen](Tests/ENTWICKLUNG.md). Der bisherige [Teststatus](Tests/TESTSTATUS-v0.22.md) beschreibt v0.22. Für v0.23 liegt noch keine Laufzeitabnahme vor. Nach Änderungen mit dem separaten, bereits vorhandenen `Build-Release.ps1` aus dem übergeordneten Ordner eine signierte Kopie bauen. Das Skript benötigt unter Windows das eigene Code-Signing-Zertifikat. Private Schlüssel und Saves bleiben ausserhalb des Releases; Testdateien vor dem Build entfernen, falls vorhanden. Die hier gelieferte Entwicklungs-ZIP ist nicht signiert.

## Fehlerbehebung und Grenzen

- `pwsh` nicht gefunden: PowerShell 7.6 installieren und erneut starten.
- Grafik unlesbar: grössere Terminalfläche, geeignete Schrift, klassischer Pixelmodus oder NO_COLOR verwenden.
- API-Ausfall: Offline-Modus aktivieren.
- Native Selbsttests mit Fehler: Meldung und Stacktrace sichern; alte Version und Save-Backup behalten.
- Die Weltkarte folgt dem Streckennetz. Das Spiel nutzt weiterhin ein Terminal ohne WPF. Die Darstellung hängt vom Host ab. Das Betriebssystem kann Fenster-Schliessbefehle abfangen; nur die interne Esc-Bestätigung wird vom Spiel kontrolliert.

## Mitwirkende

Martim Lopes Mena und Loris Mariotti – ICT M122 LB3. Technische Umsetzung und Projektentwicklung mit KI-Unterstützung; die native Abnahme und schulische Verantwortung verbleiben beim Projektteam.
