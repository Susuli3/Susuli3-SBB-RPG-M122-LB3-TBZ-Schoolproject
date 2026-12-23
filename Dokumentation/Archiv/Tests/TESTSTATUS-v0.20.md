# Teststatus v0.20

Native PowerShell 7.6 ist in der Buildumgebung nicht vorhanden. SelfTest, Demo und interaktive Terminalabnahme wurden dort nicht ausgeführt. Das neue native Testkapitel ist in SelfTest integriert. Die statischen Ergebnisse stehen unten.

## Manuelle Abnahme

1. `-SelfTest` ausführen, Fehler mit Stacktrace melden.
2. `-VisualDemo` mit ANSI und klassischem Pixelmodus vergleichen. Fenster verkleinern, Shop, Kampf und Wagen umpositionieren im Spiel prüfen. Pfeil und Doppelrahmen müssen erhalten bleiben.
3. Im Titel Alt+Shift+F3 drücken; falls der Host dies abfängt, Tests `-Archive` verwenden. Alt+F4 NICHT als Test des Spiels verwenden. ESC muss nur zum Titel zurückführen.
4. Alle drei Archivsammlungen öffnen, Zeile/Seite/Home/End/Enter/Esc prüfen. Danach normaler Farbmodus und Spielstand unverändert.
5. `CODE-GUIDE.html` offline öffnen, Suche, Links, hell/dunkel und kleine Bildschirmbreite prüfen.

## Statische Prüfungen

- 111 PowerShell-Dateien: UTF-8 BOM.
- 20 JSON/Schemata: validiert.
- 99 Manifest-Dateiverweise: vorhanden.
- HTML XML-kompatibel, 18 eindeutige Kapitel, 104 lokale Verweise: vorhanden.
- 35 Detailmasken, 146 Zeilenpaare, 2508 Terminalzellen: unabhängige Geometrieprüfung.
- 270 Dateien der Basis unverändert; Kernmechaniken, Spielerhandbuch, Sprachdaten und Originalmasken unverändert (Manifestversionen angehoben).

## Browserprüfung

Chromium mit eingebettetem unverändertem HTML-Inhalt: 18 Kapitel sichtbar, Archivnotizen verborgen, Suche, Kapitelverweis, Theme-Schalter und 390-Pixel-Fenster geprüft. Keine JavaScript-Fehler. Der direkte file://-Aufruf ist in dieser Buildumgebung gesperrt; lokale Verweisziele wurden separat statisch geprüft.
