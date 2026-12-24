# SBB JRPG – Änderungsverlauf

Aktuelle Entwicklungsversion: **v0.25**. Die Einträge beschreiben historische Änderungen, nicht die heutige Bedienung. Aktuell: [README](README.md) und [Code Guide](Dokumentation/CODE-GUIDE.html). Ältere Detailberichte liegen unter `Dokumentation/Archiv/Versionen/`. Unbekannte Veröffentlichungsdaten werden nicht ergänzt.

## v0.25 – Projektstruktur und Datenpflege

### Ein Spielfenster unter Windows (`v0.25-pakete-3`)

- Sobald die grafische Oberfläche und alle Spielmodule bereit sind, gibt der normale Windows-Start die Konsole frei. Ein bereits vorhandenes Terminal bleibt bedienbar.
- Schlägt der Fensterstart fehl, übernimmt das ursprüngliche Terminal. Spielregeln, Speicherformat und Signaturprüfung bleiben unverändert.

### Gemeinsamer PowerShell-Start (`v0.25-pakete-2`)

- SBB-JRPG-Main.ps1 prüft das signierte Paket vor dem Laden der Spielmodule. Mit -Pruefen endet der Start nach der Prüfung.
- Der separate Windows-Starter und Start.ps1 entfallen. Das Spiel installiert keine Zertifikate und benötigt zur Paketprüfung keinen GitHub-Zugriff.
- Spielversion, Spielstände, Spielregeln und Alpenfenster bleiben unverändert.

### Aktualisierte Spielpakete (`v0.25-pakete`)

- Zwei direkte Spiel-Downloads, ZIP und TAR.GZ. Beide enthalten dieselben signierten Dateien und das Alpenfenster.
- Das öffentliche Zertifikat ist im signierten Dateiverzeichnis enthalten. Archivprüfsummen stehen in den Release-Hinweisen.
- Der Windows-Starter bietet eine einmalige Einrichtung mit ausdrücklicher Zustimmung an. Der Paketstart überprüft die Dateien auch unter macOS und Linux.
- Entwicklerwerkzeuge, Tests und historische Einzelberichte bleiben im Git-Projekt. Spielhandbuch, Archivansicht und Lizenzhinweise bleiben im Spiel.
- Spielregeln und Speicherformat bleiben unverändert.

### Ursprünglicher Entwicklungsstand

- Gemeinsam lädt die sieben Sprachdateien einmal pro Sitzung. Die Weltkarte nutzt denselben geprüften XML-Leser wie die weiteren Spieldaten.
- Beide Grafikmodi beziehen alle acht Kampfanimationen aus Kampf.xml. Die drei kleinen Wagenbilder teilen sich pro Auflösung eine Maske. Farben und Abmessungen bleiben erhalten.
- Wagenkauf und Preisbestätigung greifen auf dieselbe Zuordnung im Shopkatalog zu. Die drei Wagenarten durchlaufen eine gemeinsame Transaktion.
- Die historischen Versions- und Testberichte liegen unter `Dokumentation/Archiv`. Die unveränderten Lizenzhinweise von HarfBuzzSharp und SkiaSharp stehen gemeinsam in einer Datei.
- Selbsttests verwenden standardmässig einen temporären Ordner. Die Projektprüfung erfasst alle Git-Dateien und meldet identische Inhalte.
- Keine Änderung an Parametern für Kämpfe, Routen oder Wirtschaft. Bestehende Spielstände behalten ihr Format.

## v0.24 – Alpenfenster und Einstellungen

- F11 schaltet den Fenstermodus in Avalonia um. Die Weltkarte enthält den Kantonszoom unter Z. Die bisherigen Einstellungen für Fenster und Startkarte entfallen.
- Automatische Skalierung für die nebeneinander angeordneten Kampfzüge und animierte Lichtreflexe auf den Fenstern.

- UTF-8-BOM in 29 PowerShell-Dateien ergänzt. Der Selbsttest prüft die langen Fahrplanintervalle, die aktuelle Chronik und die Syntax externer Installationslinks.

- Die sieben Projektordner aus v0.22 bleiben im Hauptverzeichnis. Fenster, Konfiguration, Importe und Werkzeuge liegen bei ihren Modulen. Die XML-Ansichten und Schemas liegen unter Assets/Oberflaeche.

- README und technisches Handbuch erklären die manuelle macOS-Installation, die Wahl zwischen Arm64 und x64 sowie den Start mit und ohne Grafikfenster.

- Das Spiel lässt sich über dieselben PowerShell-Module im Terminal und im neuen Avalonia-Fenster bedienen. Die bisherigen separaten Stationsfenster entfallen.
- Fünf Gruppen mit 38 Einstellungen, einem lokalen Profil und einem eigenen JSON-Schema. Die Auswahl zeigt Hilfetexte und eine Zugvorschau.
- Zusätzliche Tastenbelegungen, Kaufbestätigung, Animationstempo, Kartendetails und API-Cache lassen sich anpassen.
- Sicherungen rotieren in drei, fünf oder zehn Ständen. Die Spielstandauswahl kann eine gültige Sicherung in eine eigene Datei kopieren.
- Detailgrafiken für die fünf Shopartikel werden jetzt über ihre lesbaren Dateinamen geladen. Die Archivpalette bleibt erhalten.
- Die Version des Spielstands, der Streckenmassstab und die Kampfwerte bleiben unverändert.

## v0.23 – Kantonsatlas und Bahnpost

- Titel, Einführung, Fahrten und Fahrtenbuch beziehen ihre Elemente aus XML. Dieselben Rasterregeln steuern Menükarten und Shopspalten.
- Der Atlas ergänzt die Schnellübersicht um 24 Halte. Schichten aus TMX, ein SVG-Kreuz und ein bewegter Ausschnitt bilden die Karte. Die Steuerung bleibt auf der Tastatur.
- Die Abfahrt bewegt Berge, Wald und Gleise mit verschiedenen Geschwindigkeiten. Das Spiel setzt die Bilder vor der Ausgabe zusammen.
- Vier Briefe mit einmaligen Prämien. Ein kleiner SCXML-Automat schaltet den Folgeauftrag bei der Zustellung frei.
- Lokale railML-Fahrten, ein aus XSLT erzeugtes Stationsregister und zwei optionale Desktopansichten.
- Repariert wurden die Fahrtdauer im Menü, die letzte Runde beim Sieg und die Übernahme offener Haltefenster. Der Spielstand bleibt im JSON-Format der Version 1.

## v0.22 – Karriere und Balance

Fahrten folgen wieder der ursprünglichen API-Rundenskalierung (4 Minuten je Runde; 1–8 pro Abschnitt, Ersatzwert 3). Die frühere Kampfbalance bleibt auf dem bereits erhobenen 1650-Fälle-Datensatz aufgebaut; für diese Wiederherstellung wurden keine neuen Kampfsimulationen ausgeführt.

- Start bei CHF 0, überarbeitete Preise und Aufstieg S → RE → IR → IC mit Stufe, Ruf, besuchten Zielen und Regionalbossen. Standort und abgeschlossene Fahrten werden gespeichert.
- Kartenwahl verwendet die Transport API (Sitzungscache, lokaler XML-Fallback); bestätigte Fahrplan-Snapshots bleiben offline spielbar.
- Die ursprüngliche Verkürzung auf zwei bis sechs Runden wurde zurückgenommen. Ein früher Sieg speichert den Fortschritt bis zur nächsten Begegnung.
- Regionale Gegnergrenzen, Schutz und Vorbereitung, stärkere Klassenfähigkeiten, Heilungsabklingzeit, Langkampfdruck, angepasste Belohnungen und Wiederholungsabschlag.
- Native Balance-Simulation mit 1650 festen Fällen und sechs Karriere-Läufen. Vollständige CSV und Grenzen im Teststatus.
- Klassische Teststrecken bleiben im Testprogramm; keine zusätzliche Karriere-Abkürzung.

## v0.21 – Schweizer Weltkarte

- Im Fahrtenmenü lassen sich Start und Ziel auf einer Pixelkarte mit 15 Bahnhöfen und 19 Verbindungen wählen. Die Karte berücksichtigt Freischaltungen und Halterunden.
- Vor dem Speichern zeigt die Vorschau den Weg, die Dauer und die Zielregion. Im Kampf zeigt das Pausenmenü bei Kartenfahrten den Fahrtverlauf ohne Zugverbrauch.
- Das lokale XML-Netz wird gegen ein XSD-Schema geprüft. Planung, Anzeige und Eingabe laufen in PowerShell 7.6. Bei wenig Platz und ohne Farben steht eine Liste zur Verfügung.
- Handbuch, Einstieg, technische Dokumentation und Tests erweitert. Das Speicherformat bleibt bei Version 1. Bisherige Fahrplanquellen bleiben verfügbar.

## v0.20.2.1 – Dokumentationstrennung

- Technisches Handbuch in `Dokumentation/`: HTML, CSS und JavaScript als eigenständige, kommentierte Dateien.
- Lokale Verweise, Archivquelle und Regressionstests angepasst. Browseransicht und Archivpalette unverändert.
- Keine zusätzlichen Abhängigkeiten und keine Änderungen an Spielregeln, Spielständen oder Grafiken.

## v0.20.2 – HTML-Funktionskorrekturen

- JavaScript im HTML-Quelltext gegen XML-Escaping geschützt; Hell/Dunkel, Suche und Kapitelwechsel wieder funktionsfähig.
- Suche ignoriert Formatierungsleerraum, Status und Farbumschalter erhalten zugängliche Zustandsangaben.
- Dunkelmodus umfasst auch Eingabe und Umschalter; Druckdarstellung verwendet dunklen Text auf weissem Hintergrund.
- Regressionstest prüft den rohen Skripttext zusätzlich zum XML-Archivadapter. Keine Änderung der Spielmechanik, Sprites oder Archivpalette.

## v0.20.1 – Visueller Feinschliff und Quellcode-Lesbarkeit

- Fünf neue Produkt-Icons (8 × 8 Pixel), sieben individuell gezeichnete Szenenbilder und feinere Titel-/Logo-Masken. Standardzüge und klassische Masken bleiben erhalten.
- Shop verwendet je nach Breite fünf, drei, zwei oder eine Spalte. Das Sichtfenster zeigt vollständige Kartenreihen und trennt die Fusszeile ab.
- WERKSTATT-OS behält die bisherige Farbpalette, erhält Aktenindex mit Vorschau, Lesefenster, echte historische Exponate und eine persönliche Nachricht.
- HTML-Quellcode lesbar eingerückt; CSS, JavaScript und PowerShell mit erklärenden Kommentaren. Dokumentation und Tests aktualisiert.
- Keine absichtlichen Änderungen an Regeln, Preisen, Saves oder Steuerung.

## v0.20 – Detail-Pixel-CUI und Werkstattarchiv

- Neue 15 × 10 Detailmasken für Standardzüge, 9 × 6 und 6 × 6 für kleine Varianten. Halbpixel verdoppeln die vertikale Auflösung ohne zusätzliche Terminalzeilen.
- 35 Detailmasken; ursprüngliche Masken bleiben für klassische Darstellung und farblosen Fallback erhalten.
- Selbstständiger HTML-Code-Guide mit Kapiteln, Suche und eigener Gestaltung; README und Änderungsverlauf überarbeitet.
- Verstecktes, schreibgeschütztes Werkstattarchiv liest die drei aktuellen Dokumente; eigene Retro-Farbwelt und Werkstattnotizen.
- Keine beabsichtigten Änderungen an Spielregeln, Preisen, Spielständen oder bestehender Menüanordnung. Native Abnahme ausstehend.

## v0.19.5 – Wagen umpositionieren

- Beide Schritte zeigen wieder den montierten Zug und die Wagen in ihrer bisherigen Reihenfolge.
- Rahmen, Pfeil und scrollsicheres Sichtfenster bleiben erhalten.
- Bei der Zielauswahl bleibt der gewählte Wagen sichtbar beschrieben; seine bisherige Position ist vorausgewählt.
- Kauf, Kampf, Spielstände und andere Ansichten bleiben unverändert.

## v0.19.4 – Sichtbarer Auswahlfokus

- Geschlossene Rahmen, cyanfarbener Doppelrahmen und Pfeil gemeinsam.
- Sichtfenster folgt der Auswahl; keine Änderungen an Spielmechaniken.
- Selbsttests prüfen die neue Rahmengeometrie und das Seitenmodell.

## v0.19.3.1 – Zwischenkorrektur der Rahmen

- Zusätzliche Rahmenzeilen vorübergehend entfernt, um die bisherige Rasterhöhe zu erhalten. Der sichtbare Auswahlpfeil und vollständige Rahmen fehlten; v0.19.4 korrigierte diese Einschränkung.
- Historische Details: `Dokumentation/Archiv/Versionen/v0.19.3.1-Shop-Auswahlrahmen-Testfix.md`.

## v0.19.3 – Shop-Auswahlrahmen

- Geschlossene Kartenrahmen eingeführt. Die erste Implementierung hatte einen Fehler bei unterschiedlicher Kartenhöhe und älteren Layouttests.
- Historische Details: `Dokumentation/Archiv/Versionen/v0.19.3-Shop-Auswahlrahmen.md`.

## v0.19.2 – Sicherheitsabfrage beim Beenden

- Esc und Spiel beenden im Hauptmenü verlangen eine ausdrückliche Bestätigung.
- Nein vorausgewählt; Esc bricht ab. Keine Änderungen an Spielregeln oder Spielständen.

## v0.19.1 – Interaktive Pixel-CUI

- Native Pfeiltastensteuerung und sichere Escape-Navigation.
- Grosse Sprites, mehr Abstand, breite Ansichten.
- Auswahl von Wagen und Spielständen ohne Zahleneingabe im ConsoleHost.

## v0.19 – Code-Professionalisierung

- Persistierte Kampfphasen, strukturierte Aktionsresultate, getrennte Kaufregeln und sichere Menüeingaben.
- Verb-Noun-Konvention mit Kompatibilitätsaliasen, erweiterte native Tests und optionale Entwicklerwerkzeuge.
- Pixel-CUI und Balancing unverändert; siehe `Dokumentation/Archiv/Versionen/v0.19-Code-Professionalisierung.md`.

## v0.18.1 – Kampfmenüs und Layout

- Einheitlicher Kampfbildschirm mit Grund-, Spezial- und Bahnhofaktionen.
- Fortlaufende Tasten pro Menü; stabile interne Aktionsnamen; Hilfe und Zurück ohne Zugverbrauch.
- Keine farbigen leeren Fortsetzungszeilen; einheitlicher Sprite-Massstab für beide Züge.
- Handbuch, Einführung und aktuelle Dokumentation auf neue Tasten aktualisiert.
- Kampfprotokoll vom allgemeinen Verlauf getrennt; Rückzug mit Bestätigung; sichere Wagennummer-Eingabe.

## v0.18 – Pixel-CUI und Spielverständnis

- Zentrierter Pixel-Titel, RGB-Panels, drei Zugauflösungen und Szenenbilder.
- Vollständige Shopübersicht mit bestehenden Preis- und Kaufregeln.
- Drei strukturierte Einführungstexte und erweiterte Handbuchkapitel.
- Direkte Entgleisung für Spieler und Gegner sowie ungenutzte Energieaktionen entfernt; HP-Entgleisung und Reparatur bleiben.
- Animationen mit Pixel-Effekten und Rückmeldung bei tatsächlicher Entgleisung.
- Keine neue Laufzeit oder Bibliothek.

## v0.17 – Native PS7-Visualisierung

- Farbmasken, ASCII-Fallback, Themes und Animationsdefinitionen als Assets.
- Native PS7-Darstellung direkt im Spiel; C#-Prototyp entfernt.
- Aktionsabhängige Rückmeldung, HP-Übergänge, Shop-Produktkarten und Halteanzeige.
- Neue native Tests; keine Änderungen an Spielregeln, Saveformat oder Preisen.

## v0.16 – CUI-Layout und visuelle Rückmeldung

- Responsive zweispaltige Kampf-, Meldungs- und Menübereiche.
- ASCII-Zugformationen aus den tatsächlichen Wagen; sichtbare HP-Übergänge.
- Vollbildstart unter Windows Terminal mit Fallback und `-Windowed`.
- Keine absichtlichen Änderungen an Kampfregeln, Preisen oder Save-Schema.

## v0.15 – Handbuch und Datenorganisation

- 50 Markdown-Knoten in einer physischen Bibliothek; 14 einleitende Abschnitte ergänzt.
- Sieben Sprachressourcen nach Fachbereich, bestehende Textschlüssel unverändert.
- Wirtschaft, Offline-Strecken und Gegnerformationen aus PSD1 nach JSON mit Schema migriert.
- Tutorial-Schritte und statischer Shop-Katalog aus dem ausführbaren Code getrennt.
- Native PS7-Markdown-Konvertierung mit Text-Fallback; redundantes Q im Handbuch-Index entfernt.
- Saveformat, öffentliche Module und Spielregeln nicht absichtlich verändert.
- Native PowerShell-Abnahme ausstehend; keine Python-Dateien im Release.

## v0.14 – Architektur und Lesbarkeit

- Handbuchstruktur und lokalisierte Inhalte getrennt; eigene Navigation, Datenladung und Darstellung.
- Main und Tests auf Start und Koordination reduziert; vorhandene Modulgrenzen und Exporte beibehalten.
- Ansichten, Shop, Kampfergebnis, Speicherdateizugriff und Regionen getrennt.
- Ausgewählte interne Variablen ausgeschrieben; veraltete Manifest-Dateilisten korrigiert.
- Neue Struktur- und Handbuchtests, aktualisierte Demo.
- Keine beabsichtigten Änderungen an Balancing, Spielmechanik oder Saveformat.

## v0.13.2 – Handbuchbibliothek

- Bücher, Kapitel und Unterkapitel; Kontext bestimmt Einstiegsposition.
- [0] eine Ebene zurück, [Q] direkt zur ursprünglichen Spielansicht.
- Gemeinsames Kapitel Niederlage in Kampf und Depot ohne Textduplikat.
- Zusätzliche Kontexte für Spezialaktionen, Markt und Verträge.
- Keine Änderungen an Regeln, Balancing oder Saves.

## v0.13.1 – Hierarchische Handbuchnavigation

- Kontextzugriff bleibt erhalten: [H] öffnet das passende Kapitel.
- [0] und ENTER führen im Kapitel zum Inhaltsverzeichnis; erst dort zurück zum Spiel.
- [H] bleibt im Kapitel als Abkürzung erhalten.
- Native Regressionstests für die Navigationszustände ergänzt; keine Änderung an Spielregeln oder Saves.
- Native PowerShell-Ausführung in der Buildumgebung nicht verfügbar.

## v0.13 – Spielhandbuch und zentrale Sprache

- Hauptmenü: Spielhandbuch statt «Spiel erklären (für Einsteiger)».
- Elf nach Themen gegliederte Kapitel; Kontextzugriff und Inhaltsverzeichnis.
- Zentrale bearbeitbare Sprachdatei de-CH.json mit JSON-Schema.
- Menüs, Anzeigen, zahlreiche Spielmeldungen und statische Beschreibungen nutzen die Sprachdatei.
- Keine Änderung an Kampf- oder Wirtschaftsregeln; Save-Schema bleibt Version 1.
- Demo und native Selbsttests um Sprachdatei und Handbuch erweitert.
- Native PowerShell-Abnahme steht noch aus.

## v0.12.2 – Aufgeräumte Projektstruktur

- Nur Main und Tests als öffentliche PowerShell-Einstiege im Projektordner.
- Automatischer Wechsel auf PowerShell 7.6+ in `Module/System/PowerShellStart.ps1`.
- Gemeinsame UTF-8-Initialisierung und unveränderte Modulimport-Reihenfolge in `Module/System/Initialisierung.ps1`.
- CMD-Starter entfernt; Aufruf über PowerShell bleibt möglich.
- Strukturprüfungen im Selbsttest ergänzt. Demo, Spielregeln, Daten, Module und Saves unverändert.
- Native Start- und Spieltests stehen noch aus.

## v0.12.1 – Automatischer PowerShell-Start

- Spiel und Tests starten aus 5.1 oder einer zu alten PS7-Version automatisch in installiertem PowerShell >= 7.6.
- Parameter und Rueckgabecode werden weitergegeben; kein automatischer Download und keine Policy-Aenderung.
- Spielregeln, Modulversionen, Daten und Save-Schema bleiben unveraendert.
- Native Starttests stehen noch aus.

## v0.12 – PowerShell 7.6 LTS und Datenmodernisierung

- Wechsel zu PowerShell Core 7.6; erste statische Tabellen nach JSON mit Schema migriert.
- Gleiche Save-Version 1; atomarer Austausch unter Windows und Unix, optionaler ANSI-Farbmodus.
- Historischer CMD-Starter, später entfernt. Details: `Dokumentation/Archiv/Versionen/AENDERUNGEN-v0.12.md`.

## v0.11 – CUI-Einstieg, Menükategorien und Demo

- Depot zeigt kompakte Kernwerte und eine empfohlene nächste Aktion.
- Shop öffnet zunächst vier Kategorien statt elf gleichzeitiger Kaufoptionen;
  bisherige Preise, Kauf-/Vertragsfunktionen und Spielregeln bleiben gleich.
- Erste Spielrunde erhält eine überspringbare dreistufige Einführung,
  Help mit `[H]` und gesonderte Informationsseiten. Bestehende Saves
  erhalten keine erzwungene Einführung.
- Kampf zeigt Grundaktionen sofort und Spezialaktionen unter `[A]`.
  Die bisherigen Tasten bleiben intern erhalten. Konsole zeichnet
  ASCII-HP-Balken; Gegneraktion hat einen optionalen kurzen Konsolen-Puls.
- `SBB-JRPG-Tests.ps1 -Demo` demonstriert erstmals Marktpreise, Bestand,
  Wagenfähigkeiten, Verträge, Marktbeute, Bossfreischaltung und JSON-Persistenz.
- Neue, nicht-interaktive UI-/Onboarding-Regressionsprüfungen. Realer
  Windows-PowerShell-5.1-Test und manuelle UX-Abnahme bleiben erforderlich.
- Details: `Dokumentation/Archiv/Versionen/AENDERUNGEN-v0.11.md`.

## v0.10 – Ökonomie, Wagenfähigkeiten und regionale Herausforderungen

- Neues Wirtschaft-Modul: Nachfrage, Lieferbestand, automatische Erholung,
  Rückverkauf, Marktnachschub und Lieferantenaufträge.
- Neue prozentuale Klassenfähigkeiten statt kaufbarer Schüler-/VIP-Items;
  einmalige Erstattung alter Gegenstände.
- Neue Schwarzfahrer-Verteilung pro Runde, dauerhafte Verstösse durch
  Klassenchaos, Billetkontrolle einmal je Streckenabschnitt und Busse pro
  tatsächlichem Auswurf mit prozentualem Deckel.
- Dynamische Sieg-/Niederlagen-Belohnungen, Ausbaupreise ab Stufe zwei,
  neue Traktion/Energie-Upgrades, stärkere Evolutionen und Boss-Regionen.
- Neues Testpaket, alte Saves und Strecken-Snapshots bleiben nutzbar.
- Details in `Dokumentation/Archiv/Versionen/AENDERUNGEN-v0.10.md`.

## v0.9 – Kampfbelohnungen und CUI-Qualität

- Sichtbare Ergebnisansicht nach jedem Sieg / jeder Niederlage; kein
  automatisches Verschwinden der Belohnung durch die nächste Bildschirmreinigung.
- XP-Stand und nächste Stufenschwelle im Depot sichtbar; Siegergebnis im Log.
- `Battle-Loop` kann den aktiven Kampf über `[9]` ohne Rückzug speichern und
  zum Titelbildschirm verlassen; der vorhandene Save-/Snapshot-Code bleibt bestehen.
- Abrechnungen sind idempotent, falls `End-Battle` versehentlich erneut aufgerufen wird.
- Vorhandene, nicht lesbare Saves werden nicht still durch ein neues Spiel ersetzt.
- Klarere Fehlermeldung bei nichtnumerischer Wagenwahl, Statushinweise für
  Billetkontrolleur und Bahnhof-Joker sowie aktuelle Rundenressourcen.
- Shop-Meldungen bleiben bei Kauf, Fehler und Upgrade bis zur Bestätigung
  sichtbar; weitere Offline-Regressionschecks.
- Keine Änderungen an Schadensformeln, Wagen-HP, Gegnerbalance oder API-Antworten.
- `Dokumentation/Archiv/Versionen/AENDERUNGEN-v0.9.md` enthält die Details.

## v0.8.2 – Fruehspiel-Balance und Zeichensatz

- Normale Gegnerangriffe werden nach der Spielerstufe skaliert (55 % auf Stufe 1, schrittweise bis 100 % ab Stufe 6). Spielerangriffe sind unveraendert.
- Einheitliche UTF-8-Konsolenkonfiguration fuer Launcher und Tests; weiterhin `chcp.com 65001`.
- Deutsche Meldungen und Testtexte vereinheitlicht, ohne API-Logik oder Speicherschema zu aendern.
- Zusaetzliche Regressionstests zur Angriffs-Skalierung und zu einzelnen BOMs.
- Einzelheiten: `Dokumentation/Archiv/Versionen/AENDERUNGEN-v0.8.2.md`.

## v0.8.1 – Windows-PowerShell-Kompatibilitaet und Testkorrekturen

- Fehlenden Export `Initialize-WagonHealth` in `Zug.psd1` ergaenzt.
  Die Save-Migration kann damit auch aus `Speicher.psm1` ausgefuehrt werden.
- Doppelten UTF-8-BOM am Anfang von `DepotHub.ps1` entfernt.
  `#requires -Version 5.1` wird wieder richtig gelesen.
- Main und Tests setzen bei klassischem Windows-Konsolenhost `chcp.com 65001`.
- Selbsttests pruefen jetzt auch BOM-Duplikate und den Modulvertrag.
- Kampfmechanik, Halteplan, Formationsdaten, Saveformat und Menues bleiben
  unveraendert. Details in `Dokumentation/Archiv/Versionen/AENDERUNGEN-v0.8.1.md`.

## v0.8 – Halteplan, Countdown und Formationsdaten

- Neue Live-Strecken bewahren die erkennbaren Zwischenhalte und Zugabschnitte
  statt sie in drei generische Etappen umzuwandeln.
- Neue Offline-Fahrten besitzen ebenfalls einen gespeicherten Halte-Countdown;
  die klassische dreiteilige Teststrecke bleibt als gesonderte Option erhalten.
- Bahnhof-Joker wird auf der Ankunftsrunde freigegeben; Station-Nutzung und
  nicht-aufeinanderfolgende Wiederanhaenge-Aktionen bleiben unveraendert.
- Countdown, Bahnhofzustand und Fahrplandaten bleiben beim Speichern/Laden
  konstant. Kein API-Refresh eines gestarteten Kampfs.
- Formation-v2-Parser verwendet Sitzplatzfelder und reale Wagenpositionen,
  ignoriert nicht erkennbare Fahrzeugtypen und behaelt die Fallback-Formation.
- Neue Offline-Regressionstests fuer Umstiege, Countdown, Station, Saves,
  Formation und klassische Altstrecken.
- Kein WPF und keine Weltkarte. Weitere Angaben in
  `Dokumentation/Archiv/Versionen/AENDERUNGEN-v0.8.md`.

## v0.7 – Depot-Hub, Zug-Builder und segmentierte Wagen-HP

**Grundlage:** v0.6.2, vollständiger Projektstand.

- Hauptmenü → Spielstandwahl (laden, erstellen, löschen) → Depot als Hub.
- Zug-Builder trennt gekauftes Eigentum von aktiv montierten Wagen. Montieren,
  Abstellen und Umordnen bestimmen die tatsächliche Zugformation.
- Shop ist ein Untermenü des Depots; gekaufte Wagen gehen zunächst in den Bestand.
- Vier kostenlose Depot-Serviceaktionen statt einer Shop-Schaltfläche.
- Neue Wagen-HP; normale Angriffe treffen vorn, Entgleisung deaktiviert
  Wagon-Effekte. Alte Fahrgast-/Kampfsysteme bleiben erhalten.
- Alte Saves erhalten per Migration die neuen Felder; bestehende Slots und
  Backups bleiben verwendbar.
- Neue Regressionstests für HP, Builder, Migration und Save/Load.
- API-Ausbau, WPF und Weltkarte sind weiterhin bewusst ausgenommen.

Einzelheiten: `Dokumentation/Archiv/Versionen/AENDERUNGEN-v0.7.md`.

## v0.6.2 – Klarere Testmeldungen

**Grundlage:** v0.6.1; ausschliesslich Tests und Dokumentation geaendert.

- Regressionstest-Ueberschrift nennt jetzt v0.6.2.
- Erwartete Fehlermeldungen bei absichtlich beschaedigtem JSON werden
  unmittelbar vorher als `[TEST]` angekuendigt.
- Ebenso werden die erwartete Warnung beim Speichern nach der
  Wiederherstellung und das Laden ohne Hauptdatei angekuendigt.
- Die Tests bleiben unveraendert streng: Alle Assertions laufen wie zuvor.
- Keine Aenderungen an Spiellogik, Saves, API, Layout oder Modulen.

Einzelheiten: `Dokumentation/Archiv/Versionen/AENDERUNGEN-v0.6.2.md`.

## v0.6.1 – Fehlerbehebung bei wiederholtem Speichern

**Grundlage:** v0.6; reines Speicher- und Regressionstest-Update.

- Behebt den Windows-PowerShell-5.1-Fehler bei `File.Replace`:
  Der dritte Parameter erhaelt einen gueltigen temporaeren Backup-Pfad
  statt `$null`, das als leere Zeichenkette ankommen konnte.
- Wiederholte Autosaves, Depot-Kaeufe, neue Routen und bestehende Save-Slots
  werden nicht mehr durch diesen Fehler beim Ersetzen blockiert.
- Die drei bisherigen Backups und JSON-Schema 1 bleiben bestehen.
- Neue Regressionstests pruefen fuenf aufeinanderfolgende Speicherungen,
  gespeicherten Etappenfortschritt, Backup-Rotation und Dateibereinigung.
- Keine beabsichtigten Aenderungen an Kampf, API, GUI, Daten oder Layout.

Einzelheiten: `Dokumentation/Archiv/Versionen/AENDERUNGEN-v0.6.1.md`.

## v0.6 – Stabilitaet, strukturierte Aktionen und sichere Saves

**Grundlage:** v0.5.2 mit Dokumentationsarchiv.

- Weitere automatische Regressionstests ohne zusaetzliche Pflichtmodule.
- Bahnhof- und Personengruppen-Aktionen geben strukturierte Ergebnisse an
  den Kampfablauf; Texte bestimmen nicht mehr den Zugverbrauch.
- Atomare Save-Ersetzung und Wiederherstellung aus drei Backups.
- Statische Beschreibungstexte und Compliance-Grenzen in `.psd1`-Tabellen.
- Modulmanifeste als einzige Quelle der Funktions-Exporte; Zug ist nicht
  mehr auf die Anzeige fuer Wagen-Bezeichnungen angewiesen.
- Keine beabsichtigte Aenderung an Balancing, API, WPF oder Save-Feldnamen.

Einzelheiten: `Dokumentation/Archiv/Versionen/AENDERUNGEN-v0.6.md`.

## v0.5.2 – Layout-Reparatur

**Grundlage:** v0.5.1.

- Wagen verwenden gemeinsame berechnete Spaltenbreiten über den ganzen Zug.
- Schmale Fenster zeigen alle Wagen im gleichen mehrzeiligen Layout.
- Depot-Taste, Artikel, Preis und Beschreibung erhalten gemeinsame Breiten
  über alle drei Kategorien hinweg.
- Lange Depot-Beschreibungen bleiben vollständig, ohne Tabellenköpfe.
- Zug- und Kampfstatus verwenden wieder vertraute beschriftete Zeilengruppen.
- Streckendetails verwenden die bekannten Feldpaare mit dynamischer Breite.
- Ereignismeldungen umbrechen nur in der Anzeige; gespeicherte Meldungen
  werden nicht geändert.
- Der Modul-Router verwendet `Import-Module -Force`, um ältere geladene
  Modulfassungen im selben PowerShell-Prozess zu aktualisieren.
- Die Layout-Selbsttests prüfen breite und schmale Konsole sowie Wagon-/Depot-Ausrichtung.

**Nicht beabsichtigt geändert:** Kampfregeln, Depot-Kaufaktionen, Balancing,
Datentabellen, API-/Offline-Verhalten, Save-Format, Modulorganisation und
`-SelfTest`/`-Demo`. Keine Emojis in den Spieltexten.

**Prüfung:** Statische Checks; echter Laufzeittest unter Windows PowerShell
5.1 ist weiterhin auf dem Zielrechner erforderlich.

## v0.5.1 – Zurück zum vertrauten Menü-Stil

Die v0.5 hatte neue Tabellenüberschriften eingeführt, obwohl nur die
Leerschläge dynamisch werden sollten. v0.5.1 korrigierte diesen Ansatz:

- Tabellenüberschriften für Depot, Wagen, Kampfstatus, Route, Inventar und
  Save-Slots entfernt.
- Ursprüngliche, ausführliche Depot-Erklärungen aus dem lesbaren Zweig
  wiederhergestellt.
- Optionen der Depot-Kategorien wieder einheitlich ausgerichtet.
- Lange Beschreibungstexte mit Umbruch statt Kürzung.
- Vertraute beschriftete Status- und Wagenzeilen statt Tabellenansichten.
- Layout-Tests angepasst, ohne Kampfregeln, Preise, API, Saves oder Zugwerte
  absichtlich zu ändern.

**Historische Einschränkung:** v0.5.1 enthielt noch Fehler bei Layout-Tests
und übergreifender Spaltenausrichtung; v0.5.2 korrigiert diese Fälle.

## v0.5 – Erstes dynamisches Raster (später überarbeitet)

Das neue `Module/Anzeige/Raster.ps1` berechnete Spalten aus tatsächlichen
Werten und orientierte den Zeilenumbruch an der Konsolenbreite.

- `Format-Grid`/`Show-Grid` wurden zunächst für Tabellenansichten verwendet.
- Wagen, Depot, Kampfwerte, Inventar, Strecke und Save-Slots wurden auf
  dynamische Rasteranzeigen umgestellt.
- Bei sehr schmalen Fenstern gab es eine vertikale Darstellung.
- Überschriften passten sich der Terminalbreite an.
- Erste Selbsttests prüften die Spaltenausrichtung und Textumbrüche.

**Wichtig:** Das waren Zwischenlösungen. Die sichtbaren Tabellenköpfe und
die damaligen `Format-Grid`/`Show-Grid`-Aufrufe wurden später zurückgenommen.
Die aktuelle v0.5.2 soll das alte Layout mit berechneten Abständen erhalten.
Spielregeln, Preise, Zugabläufe, API-Fallback, Saves, sieben Module und sechs
Datentabellen sollten unverändert bleiben.

## v0.4 – UI-Korrekturen und eindeutige Streckenquelle

**Grundlage:** offizielle v0.3.

- `Neue Route` zeigt im Log und als Rückmeldung die verwendete Quelle:
  `LIVE-API`, manuelles `OFFLINE` oder `OFFLINE (API-Fallback)`.
- `Get-Route` speichert die Unterscheidung im vorhandenen `Source`-Feld;
  alte Offline-Saves bleiben als `OFFLINE (simuliert)` interpretierbar.
- `Zugstatus und Strecke` zeigt dieselbe Quellkennzeichnung.
- Depot-Optionen `[1]` bis `[A]` verwenden erstmals eine gemeinsame
  Anzeigehilfe statt individuell gesetzter Leerzeichen.
- Bereits freigeschaltete oder maximale Upgrades werden angezeigt.
- Personen-Item-Optionen `[S]` und `[V]` verwenden `Show-MenuOption`.
- `-SelfTest` ergänzt Prüfungen der Quellkennzeichnung für alte und neue Saves.

**Unverändert:** Kampfberechnungen, Kosten, Gegenstände, Zufall, Autosave,
Backups, Entwicklung, sieben Module, sieben Standard-Manifeste, sechs
Datentabellen und JSON-Schema 1. Die API-Auslastung aus `journey.capacity2nd`
bleibt fachlich ungeprüft; Live-Gegnerformationen bleiben experimentell.

## v0.3 – Datentabellen und konventionelle Modulmanifeste

**Offizielle v0.3 und Grundlage der späteren Versionen.**

- Sieben echte PowerShell-Module mit gleichnamigen `.psd1`-Manifesten
  (z. B. `Zug.psd1` neben `Zug.psm1`).
- Sechs Datentabellen in `Daten/`: Wagenarten, Zugentwicklungen,
  Personengruppen, Offline-Strecken, Gegnerformationen und Depot-Upgrades.
- Die Spiellogik bleibt in lesbaren, kommentierten `.ps1`-Dateien.
- Keine beabsichtigte Änderung der Kampfregeln, Preise, Saves,
  API-Fallback-Mechanik oder Befehle.
- Die ausgelieferten Quellen waren unsigniert.

Die zuvor erwogene Variante mit `*-Manifest.psd1`-Dateinamen wurde verworfen
und zählt **nicht** als eigenständige offizielle Version.

## v0.2 – Vereinfachung ohne Gameplay-Änderungen

- Manifeste als einzige Exportliste; doppelte Exporte entfernt, Save-Pfad zentralisiert.
- Sieben damalige Module; keine absichtlichen Änderungen an Spielregeln. Details: `Dokumentation/Archiv/Versionen/CHANGELOG-v0.2.md`.

## v0.1R – Historischer Lesbarkeits-Refactor

Auf Basis von v0.1 mit denselben sieben `.psm1`-Modulen und Manifesten:

- Zusammengedrängte Anweisungen wurden in lesbare Blöcke aufgeteilt.
- Aussagekräftigere lokale Variablennamen und präzisere Dateikommentare.
- Klarere Reihenfolge von Menüwahl, Aktion, Autosave und Gegenzug.
- Verständlichere Depot-Kostenprüfung, Upgrades und Meldungen.
- Kommentierter API-Fallback, drei Streckenabschnitte, Backup-Rotation,
  Passagierwerte und aktivierte Wagen-Effekte.

Beabsichtigt waren **keine Änderungen** an Kampfregeln, Zufall, Zahlen,
Anzeigen, API-Adressen, Save-Schema, Funktionsnamen, Exporten oder Startbefehlen.

Die separate v0.2 war eine alternative Vereinfachungsrichtung; die offizielle
v0.3 wurde aus dem **lesbaren v0.1R-Zweig** entwickelt.
