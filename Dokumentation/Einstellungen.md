# Einstellungen

Das Netz im Kantonsatlas enthält 39 Bahnhöfe. Die Optionen gelten für alle Spielstände.

## Darstellung

| Einstellung | Auswahl | Funktion |
|---|---|---|
| Grafikmodus | Automatisch / PowerShell / Avalonia | Automatisch startet das Grafikfenster, falls verfügbar. Wechsel beim nächsten Start. |
| Fenster | Vollbild / Fenster / Rahmenlos | In Avalonia sofort. Der Terminalstart unterstützt Vollbild unter Windows. |
| Skalierung | Auto / 75 % / 100 % / 125 % / 150 % / 175 % / 200 % | Das Grafikfenster passt den Inhalt an die Fenstergrösse an. Grössere Schrift zeigt weniger Zeilen. |
| Pixelstil | Detail / Klassisch | Detail zeichnet zwei Bildpunkte je Zelle. Klassisch verwendet die ursprünglichen Masken. |
| Zuggrösse | Gross / Adaptiv / Mittel / Klein | Grosse Züge belegen bei Platzmangel mehrere Reihen. |
| Abstände | Automatisch / Kompakt / Luftig | Legt den Abstand zwischen Kartenreihen fest. |
| Karten | Zentriert / Links | Richtet kurze Kartenreihen im verfügbaren Platz aus. |
| Farben | Automatisch / Monochrom | Ohne Farben stehen Klartext und Listen zur Verfügung. |
| Farbwelt | Standard / Nacht / Kontrast | Die Vorschau zeigt Text und Auswahl. Das Werkstattarchiv behält seine Farben. |

## Bewegung

| Einstellung | Auswahl | Funktion |
|---|---|---|
| Animationen | Ein / Aus | Schaltet alle bewegten Szenen und Kampfabläufe ein oder aus. |
| Tempo | 100 % / 150 % / 200 % / 50 % | Ein höherer Wert verkürzt die Wiedergabe. |
| Kampfanimationen | Voll / Kurz / Aus | Kurz zeigt einen kompakten Ausschnitt der Aktion. |
| Abfahrt | Bewegt / Ruhig / Aus | Bei ruhigem Hintergrund bewegt sich nur der Zug. |
| HP-Änderungen | Ein / Aus | Zeigt die HP-Differenz beim animierten Lebensbalken. |
| Bewegung reduzieren | Aus / Ein | Unterdrückt fahrende Züge, Blitze und Übergänge. Andere Einstellungen bleiben gespeichert. |
| EVO-Szene | Ein / Aus | Zeigt nach einer erfolgreichen Zug-Evolution den neuen Zug. |

## Bedienung

| Einstellung | Auswahl | Funktion |
|---|---|---|
| Zusätzliche Tasten | Keine / WASD / IJKL | Die Pfeiltasten bleiben immer verfügbar. Gilt ausserhalb von Texteingaben. |
| Am Rand umlaufen | Aus / Ein | Wechselt am Ende eines Kartenmenüs wieder zum Anfang. |
| Menüauswahl merken | Aus / Ein | Merkt die Auswahl pro Menü in dieser Sitzung. Sicherheitsabfragen beginnen immer bei Nein. |
| Erste Auswahl | Seitenanfang / Fokus folgen | Zeigt bei der ersten Auswahl wieder den Seitenkopf, sofern die Karte Platz hat. |
| Kauf bestätigen | Ab CHF 100 / Immer / Nie | Vor dem Kauf im Wagen- und Verbesserungsshop nachfragen. |
| Rückzug bestätigen | Ein / Aus | Verhindert ein versehentliches Aufgeben des Kampfs. |
| Beenden bestätigen | Ein / Aus | Gilt am Titelbildschirm. Das Schliessen des Grafikfensters fragt immer nach. |
| Produktdetails | Ein / Aus | Zeigt die Beschreibung und Wirkung der Artikel im Shop. |
| Meldungen pro Seite | 2 / 1 / 3 / 4 | Anzahl der letzten Aktionen je Zug im Kampf. |

## Weltkarte

| Einstellung | Auswahl | Funktion |
|---|---|---|
| Fahrplandaten | API zuerst / Offline | Gilt für neue Fahrten. Lokale railML-Dateien können separat gewählt werden. |
| Standardkarte | Übersicht / Kantonsatlas / Zuletzt benutzt | Die nächste Planung öffnet die gewählte Ansicht. Detailhalte benötigen den Atlas. |
| Relief | Detail / Einfach | Einfach reduziert die Landschaft auf einen ruhigen Hintergrund. |
| Bahnhofsnamen | Alle / Route und Fokus / Nur Fokus | Reduziert Beschriftungen in der Übersicht. Punkte bleiben erreichbar. |
| Strecke hervorheben | Ein / Aus | Markiert den gewählten Weg auf der Karte. |
| Fahrplanzeiten | Ein / Aus | Zeigt Ankunft und Abfahrt neben den Spielrunden. |
| Restzeit | Ein / Aus | Zeigt den Countdown zur nächsten Station im Fahrtenmenü. |
| API-Wartezeit | 10 s / 3 s / 5 s / 15 s / 30 s | Danach verwendet die Planung das lokale Netz. |
| Fahrplan-Cache | 5 min / 15 min / 30 min / Aus | Speichert Abfragen nur während dieser Sitzung. Wechsel leert den Cache. |
| Zugformation | Automatisch / Simuliert | Echte Wagenlisten benötigen den konfigurierten API-Zugang und eine Zugnummer. |

## System

| Einstellung | Auswahl | Funktion |
|---|---|---|
| Sicherungen je Spielstand | 3 / 5 / 10 | Die letzten Speicherstände rotieren automatisch. Ältere Kopien bleiben bei einer Reduktion erhalten. |
| Letzten Spielstand merken | Ein / Aus | Markiert den zuletzt geöffneten Spielstand in der Auswahl. |
| Speicheranzeige | Ein / Aus | Zeigt die letzte erfolgreiche Speicherung in der Menüleiste. |
| Fensterdiagnose | Aus / Ein | Zeigt Raster, Fenstergrösse und Skalierung im Grafikfenster. |
| Diagnoseprotokoll | Aus / Ein | Speichert Start, Renderer und Fehlercode lokal ohne API-Schlüssel. |
