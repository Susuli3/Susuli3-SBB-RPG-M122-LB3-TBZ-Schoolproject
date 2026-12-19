# Handbuch bearbeiten

Die drei Bücher stehen direkt in den Ordnern `Grundlagen`, `FahrtenUndKampf` und `DepotUndWirtschaft`. Unterordner entsprechen Kapiteln. `Gemeinsam` enthält Inhalte, die aus mehreren Büchern geöffnet werden können.

## Texte ändern

Öffne die gewünschte `.md`-Datei. Die erste Zeile ist die Überschrift (`# Titel`), danach folgen Absätze und optional Markdown-Listen oder Zwischenüberschriften. `Buch.md` und `Kapitel.md` sind die jeweiligen Einstiegsseiten. Die Vorschau in VS Code lässt sich mit `Ctrl+Shift+V` öffnen.

## Neue Kapitel hinzufügen

1. Lege die Markdown-Datei im passenden Buch an.
2. Füge in `Struktur.json` eine eindeutige ID mit `Datei` (relativer Pfad) und `Kinder` (Liste der Unterkapitel-IDs) hinzu.
3. Ergänze die neue ID unter `Kinder` des gewünschten Elternknotens. Mehrfach verwendete Kapitel erhalten nur eine Datei.
4. Ergänze bei Bedarf einen Kontextpfad in `Kontexte`. Keine Zyklen anlegen.
5. Starte das Spiel neu und führe `SBB-JRPG-Tests.ps1 -SelfTest` aus.

`Navigation.json` enthält nur die kurzen Bedienungstexte. Die eigentliche Handbuchlogik liegt in `Module/Anzeige/Handbuch/`. Die übrigen Spieltexte stehen in `Sprache/de-CH/`.
