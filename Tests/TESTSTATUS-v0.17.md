# Teststatus v0.17 – Native PS7-Visualisierung

## Durchgeführt (statisch, ausserhalb von PowerShell)

- 101 PowerShell-Dateien: gültiges UTF-8, genau ein BOM.
- 20 JSON-Daten-/Schema-Paare validiert.
- 14 Sprite-/ASCII-Paare: Zeichen und Zeilenbreiten geprüft.
- 8 Animationsdefinitionen: Schema, Bewegung und Effektlängen geprüft.
- 495 literale Sprachreferenzen und 92 Manifest-Dateipfade geprüft.
- 8'640 unabhängige Layout-Rechenfälle (Breiten 25–240; 1–20 Segmente, zwei Spritegrössen). Kein nativer Renderer-Test.
- 44 Kernimplementierungs- und Datendateien aus v0.16 unverändert (Zug, Speicher, Wirtschaft, Kampfregeln, Strecke; Manifeste ausgenommen).
- Shop-Daten und Handbuchstruktur unverändert; alle bisherigen Sprachkategorien erhalten.
- Keine C#-Quelldateien oder Fremdbibliotheken.

## Nicht durchgeführt

PowerShell 7.6 ist in der Build-Umgebung nicht installiert; Netzwerkdownload war nicht möglich. Weder der native Parser noch die automatischen Selbsttests, der Terminal-Host und die Animationen wurden dort ausgeführt. Keine Signatur ausgestellt. Bitte auf dem Zielrechner mit eigener Signierung prüfen.

## Native Prüfung auf dem Zielrechner

1. `./SBB-JRPG-Tests.ps1 -SelfTest` (inkl. Parser, BOM, Ressourcen und visuellen Regressionen).
2. `./SBB-JRPG-Tests.ps1 -Demo`.
3. `./SBB-JRPG-Main.ps1 -Offline`: Titel, Depot, Zugbau und Shop besuchen. Preise, Bestände und verfügbare Aktionen prüfen; einen Wagen kaufen und montieren.
4. Einen Kampf beginnen; Angriff, Essen, Verteidigung und ggf. Spezialaktionen ausprobieren. Tatsächliche HP-Änderungen und Meldungen mit den Animationen vergleichen.
5. Fensterbreite und -höhe verkleinern und erneut ein Menü aufrufen: grosse Sprites, kleinere Sprites und Textfallback prüfen. Bei der Eingabe erfolgt keine Live-Neuanordnung; nach dem nächsten Bildschirmaufbau gilt die neue Grösse.
6. Einstellungen: Farben und Animationen separat deaktivieren und wieder aktivieren. ASCII-Fallback ohne Farbinformation muss lesbar bleiben.
7. Speichern und erneut laden; die Kämpfe und der Save-Schemawert bleiben kompatibel.
8. Optional: `./SBB-JRPG-Tests.ps1 -VisualDemo` verwendet dieselben Anzeigefunktionen ohne Spielstand.

Vollbild ist weiterhin eine Best-Effort-Funktion für Windows Terminal. Schriftgrösse, DPI und dauerhafte Maus-/Fensterinteraktion werden vom Terminal bestimmt. Animationen zeichnen nur ihren abgegrenzten Zeilenbereich neu, nicht die ganze Spielansicht.
