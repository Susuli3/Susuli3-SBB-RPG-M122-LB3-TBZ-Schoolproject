# Prüfstatus v0.18

Die nativen PS7-Tests wurden aktualisiert. PowerShell 7.6 ist in der Build-Umgebung nicht installiert; native Ausführung und visuelle Abnahme stehen aus.

Prüfen auf Windows: `./SBB-JRPG-Tests.ps1 -SelfTest`, `-Demo` und `./SBB-JRPG-Main.ps1 -Offline -Windowed`.

Manuell prüfen: Titelbild bei kleinen und grossen Fenstern, alle acht Shop-Käufe, Markt und Verträge, Einführungsnavigation, H-Kontexte, automatische Entgleisung bei 0 Wagen-HP, Wiederanhängen, Ergebnisanzeige, Abschalten der Animationen. Keine echte Maus-GUI oder geografische Weltkarte.

Statische Prüfung: 100 PowerShell-Dateien mit genau einem UTF-8-BOM; 20 JSON-Schemas; 424 eindeutige literale Sprachschlüssel; 53 Handbuchknoten, 61 Pfade, 14 Kontexte; 35 Pixelmasken; 91 Manifest-Dateipfade und 152 vorhandene Export-Funktionsnamen (auch gemeinsam geladene Dateien); 20736 unabhängige Breitenberechnungen. Kein nativer Testlauf.
