# Teststatus v0.20.2.1

## Änderung

Das technische Handbuch liegt unter `Dokumentation/`. HTML enthält die Inhalte, CSS die Gestaltung und JavaScript die Browserinteraktion. Der Archivleser erhält nur den HTML-Pfad. Die ursprüngliche CSS- und JavaScript-Logik bleibt unverändert; die CDATA-Grenzen sind nicht mehr nötig.

## Prüfungen

- HTML und XML unabhängig geparst: 18 Kapitel, eindeutige IDs und passende Navigation.
- Alle lokalen HTML-Verweise und beide Ressourcen geprüft. CSS und JavaScript entsprechen v0.20.2 abgesehen von Einrückung und Kommentaren.
- Node.js: Syntaxprüfung und Ausführung der separaten JavaScript-Datei gegen ein simuliertes DOM mit den tatsächlichen Kapiteltexten (Suche, Kapitelnavigation, Hell/Dunkel, Archivnotizen).
- Native Regressionstests prüfen die getrennten Dateien, lokale Verknüpfungen und den unveränderten Skripttext. Alle 18 Akten bleiben für den XML-Adapter erreichbar.
- Spielregeln, Assets (ausser Versionsüberschrift), Spielstandstruktur und Archivpalette unverändert.

## Offene manuelle Abnahme

PowerShell 7.6 und ein Browser-Renderer sind in der Buildumgebung nicht verfügbar. Die simulierte Browserinteraktion ersetzt keinen echten Browsertest.

1. ZIP entpacken. `Dokumentation/CODE-GUIDE.html` lokal öffnen. Suche, Hell/Dunkel, Kapitelverweise und Druckvorschau testen.
2. `./SBB-JRPG-Tests.ps1 -SelfTest` ausführen.
3. `./SBB-JRPG-Tests.ps1 -Archive` öffnen, eine technische Akte lesen und zurückkehren.
