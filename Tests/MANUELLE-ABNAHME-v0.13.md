# v0.13 Abnahme

1. `pwsh -NoProfile -File ./SBB-JRPG-Tests.ps1 -SelfTest` ausführen.
2. `pwsh -NoProfile -File ./SBB-JRPG-Tests.ps1 -Demo` ausführen. Acht Abschnitte prüfen.
3. Hauptmenü [H]: 11 Kapitel; Kapitel öffnen, [H] zurück zum Inhaltsverzeichnis, [0] zurück zum Hauptmenü.
4. Im Depot, Shop, Builder, Kampf und Fahrten [H] prüfen. Im Kampf muss die Runde gleich bleiben.
5. In de-CH.json Hauptmenue.Spielhandbuch umbenennen, neu starten, Beschriftung prüfen. Wiederherstellen.
6. Shoppreise und Warenbestand prüfen, Wagen kaufen/montieren. Bestehenden Spielstand nur mit vorheriger Sicherung laden.
7. In schmalem Terminal lange Handbuchabsätze prüfen.

Automatische Prüfungen in der Buildumgebung: JSON-Schema, alle wörtlichen Textschlüssel, aufgelöste statische Daten gegen v0.12.2, Archivstruktur. Kein natives pwsh verfügbar.
