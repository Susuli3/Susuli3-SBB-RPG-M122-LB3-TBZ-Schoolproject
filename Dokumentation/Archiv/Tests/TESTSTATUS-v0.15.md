# Teststatus v0.15 – Handbuch und Datenorganisation

## In der Buildumgebung geprüft

- 18 JSON-Dateien entsprechen ihren jeweiligen Draft-2020-12-Schemas (Python jsonschema).
- 50 Markdown-Knoten und 14 Kontextpfade entsprechen v0.14; die ursprünglichen Titel und Absätze sind unverändert, 14 Einleitungen wurden ergänzt.
- 418 unabhängige Python-Pfad-/Navigationsvergleiche gegen die alte Struktur erfolgreich. Das ist kein PowerShell-Laufzeittest.
- 479 allgemeine Sprachtexte und die acht Handbuch-Navigationstexte unverändert; alle 31 Sprachkategorien vorhanden.
- Drei konvertierte PSD1-Datentabellen entsprechen den ursprünglichen Literalwerten; die vier bisherigen JSON-Definitionen sind unverändert.
- 525 statisch erkennbare Textverweise und 210 statische Datei-/Manifestpfade geprüft. Alle acht öffentlichen Exportlisten unverändert.
- Kampf-, Speicher-, Zug- und Wirtschaftslogikdateien (PS1) unverändert. Tutorial-Textreihenfolge und Shopkategorien entsprechen der Basis.
- 94 PowerShell-Quelldateien mit genau einem UTF-8-BOM.

## Noch auf echter PowerShell 7.6 auszuführen

Die Buildumgebung besitzt kein `pwsh` und konnte es nicht aus dem Netz beziehen. Die nativen Tests wurden erweitert, aber nicht ausgeführt. Kein Anspruch auf einen bestandenen nativen Lauf oder plattformübergreifende Freigabe.

1. `./SBB-JRPG-Tests.ps1 -SelfTest` (Parser, Modulimporte, JSON, Markdown-Konvertierung, Texte, Spielregeln und Save-Rundlauf).
2. `./SBB-JRPG-Tests.ps1 -Demo` (inklusive neuer Ressourcen, ohne Online-API).
3. `./SBB-JRPG-Main.ps1 -Offline` und manuell prüfen: erster Start und Einführung, Shopkategorien und Wagenpreise, [H] im Kampf und im Depot, geteiltes Kapitel Niederlage, [0] und [Q] (Q am Bibliotheksindex nicht sichtbar), Umlaute und Markdown-Umbrüche.
4. Mit `$env:NO_COLOR = '1'` das Handbuch erneut prüfen (umgebrochener Markdown-Quelltext). Danach `Remove-Item Env:NO_COLOR`.
5. Bei Bedarf mit einer Kopie eines alten Spielstands starten. Das Save-Schema bleibt Version 1.

Die Spielmechanik wurde nicht absichtlich geändert. Portable PowerShell, WPF und weitere dynamische Menükonvertierungen sind nicht Bestandteil dieser Ausgabe.
