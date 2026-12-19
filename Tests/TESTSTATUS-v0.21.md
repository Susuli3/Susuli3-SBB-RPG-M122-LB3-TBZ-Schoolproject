# Teststatus v0.21 – Schweizer Weltkarte

## Ausgeführt

- PowerShell 7.6.9 unter Linux mit isoliertem Testspielstand. Der native Selbsttest prüft unter anderem Projektstruktur, Spielregeln, Speicherung, Sprache, Handbuch, Archiv und Weltkarte.
- Das Kartennetz wurde mit allen 210 gerichteten Start-Ziel-Paaren bei vollständiger Freischaltung geprüft. Die Tests gleichen Fahrtkosten mit den Halteintervallen ab und prüfen Sperren, echte Speicherung und erneutes Laden.
- Ein unabhängiger Vergleich der berechneten Reisekosten mit dem Floyd-Warshall-Algorithmus ergab für alle 398 erreichbaren Start-Ziel-Paare über die drei Freischaltungsstufen dieselben Werte.
- Ungültige Stationsverweise, null Spielzüge, eine Position am Kartenrand und eine DTD im XML werden abgewiesen.
- Für Zürich HB bis Genève ergeben sich 15 Spielzüge bis zur Ankunft. Die Vorschau stimmt mit dem Countdown der Kampflogik überein.
- Der interaktive Test lief in einem Linux-Pseudoterminal. Er führte vom Depot über die Karte zum Kampf und anschliessend über die Verlaufskarte zum Speichern und Beenden. Die Kampfrunde blieb beim Betrachten der Karte unverändert.
- Zusätzlich geprüft wurden der Abbruch in allen drei Schritten, Pfeiltasten, Tab, Home, End, Enter, Leertaste, gesperrte Ziele und die kompakte Liste mit NO_COLOR. Das Layout wurde für alle Kombinationen von 70 bis 148 Spalten und 14 bis 30 Kartenzeilen berechnet.

## Selbst wiederholen

Im entpackten Projektordner mit PowerShell 7.6 oder neuer ausführen.

```powershell
./SBB-JRPG-Tests.ps1 -SelfTest
./SBB-JRPG-Main.ps1 -Offline -Windowed
```

Wähle im Depot die Fahrten und dann die Weltkarte. Plane Zürich HB bis Bern über Olten. Die Vorschau muss sieben Züge zeigen. Bestätige die Fahrt und starte Aktuelle Strecke. In der ersten Kampfrunde zeigt die Karte im Pausenmenü Olten in drei Zügen an.

## Offen

Die Darstellung unter Windows Terminal und macOS, der automatische Vollbildstart, die Signierung sowie echte Live-Abfragen wurden für diese Version nicht geprüft. Das ZIP ist eine unsignierte Entwicklungsversion.
