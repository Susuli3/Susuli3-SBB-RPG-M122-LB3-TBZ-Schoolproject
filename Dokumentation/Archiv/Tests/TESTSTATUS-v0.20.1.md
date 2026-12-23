# Teststatus v0.20.1

PowerShell 7.6 steht in der Buildumgebung nicht zur Verfügung. Native Selbsttests und manuelle Windows-Terminal-Abnahme wurden nicht ausgeführt. Die neuen Prüfungen werden von SelfTest aufgerufen.

## Manuelle Abnahme

1. `./SBB-JRPG-Tests.ps1 -SelfTest` im Projektordner ausführen.
2. Shop bei 80, 120 und 172 Zeichen Breite und verschiedenen Höhen öffnen. Traktionsantrieb wählen; Rahmen/Pfeil sowie die komplette Karte müssen sichtbar sein, Fusszeile separat. Extrem kleine Fenster können eine einzelne überhohe Karte nur ausschnittweise zeigen.
3. Alt+Shift+F3 im Titel oder `./SBB-JRPG-Tests.ps1 -Archive`. Alle Akten, Museum und persönliche Nachricht prüfen. Esc führt zurück; das bisherige Farbthema wird wiederhergestellt.
4. Browser: Code Guide lokal öffnen, Suche, Kapitelverweise, Hell/Dunkel, Druck und Quellcode prüfen.
5. Klassische Masken mit `SBB_JRPG_CLASSIC_PIXELS=1` und Farb-Fallback prüfen.

## Statische Prüfungen

- 114 PowerShell-Dateien mit UTF-8 BOM; 20 JSON-Schemas validiert; 102 Manifest-Dateiverweise vorhanden.
- 18 eindeutige HTML-Kapitel und 107 Verweise gültig; 35 Detailmasken mit 2578 Zellen validiert.
- 16380 unabhängige Geometriefälle für vollständige Kartenreihen und Fokus geprüft.
- Originale Archivfarbwerte, Zugmasken und Sprach-/Handbuchdaten bytegenau identisch. Kernregeln nur mit Kommentaren bzw. Manifestversion geändert.

## HTML / JavaScript

CSS-Regeln sind bis auf Formatierung, Kommentare und abschliessende Semikola identisch zur v0.20. Codebeispiele sind unverändert. Node.js prüfte die JavaScript-Syntax und die Suche, Kapitelwechsel, Theme-Umschaltung sowie Ausschluss der Archivnotizen mit einem simulierten Dokument. Der Chromium-Renderer steht in dieser Umgebung nicht zur Verfügung; eine echte Browser- und native Terminalabnahme ist offen.
