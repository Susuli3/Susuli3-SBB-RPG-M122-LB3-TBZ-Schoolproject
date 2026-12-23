# Teststatus v0.19.1

- 108 PowerShell-Dateien: genau ein UTF-8 BOM, gültige UTF-8-Kodierung.
- 20 JSON-Schemata validiert.
- 97 Manifest-Dateireferenzen vorhanden.
- 230 Dateien unverändert gegenüber v0.19; Pixelassets und Kernregeln unverändert (Versionsmetadaten ausgenommen).
- 32350 unabhängige Python-Referenzrechnungen für Fokus und Spritebreite.
- Neue native Tests für Fokusnavigation und grosse Sprites in Tests/Visualisierung.ps1.

Nicht ausgeführt: PowerShell-Parser, SelfTest, interaktive Tastatur- und Terminaltests. pwsh ist in der Buildumgebung nicht verfügbar. Bei langen Ansichten wird die Fokuszeile verwendet; Fokusmarkierung in den Karten nur bei vollständig sichtbarer Ansicht. Kein Live-Reflow während blockierender Eingabe.
