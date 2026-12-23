# Assets – v0.25

`Sprites/Detail/` spiegelt 33 Originalmasken in doppelter vertikaler Auflösung. Standardzüge wurden neu gestaltet; kleine Zugvarianten behalten ihre Silhouette. Produkt-Icons sind neu 8 × 8 Bildpunkte (8 × 4 Zellen), Szenen und Titel/Logo sind individuell verfeinert. Die klassische Grafik bleibt unverändert. Die ursprünglichen Masken bleiben als Fallback erhalten. `Sprites/Archiv/Terminal.txt` ist eine bewusst niedrig aufgelöste Werkstatt-OS-Grafik. Kein Bildformat oder externer Renderer erforderlich.

## Schweizer Weltkarte

`Karten/Schweiz.tmx` enthält zwei CSV-Schichten. `Karten/Farben.svg` zeigt die Kacheln im Editor. Die drei Rechtecke in `Karten/Schweizerkreuz.svg` liefern die Flagge. `Karten/Schweiz.txt` enthält das klassische Relief mit 120 × 48 Farbfeldern. `Karten/Palette.json` ordnet die Zeichen RGB-Farben zu. Änderungen am Relief beeinflussen weder die Strecken noch die Spielzeit. Die Bahnhöfe und Gleise stehen in `Module/Strecke/Daten/Schweiz.xml`.

PowerShell skaliert zuerst die Landschaft, legt die Gleise und danach die gewählte Route darüber. Bahnhofsschilder werden zuletzt auf freien Zellen platziert. Eine Terminalzelle zeigt zwei Farbfelder übereinander. Die Kartenpalette ist unabhängig vom Werkstattarchiv.

## Pixelgrafik (PS7)

- `Sprites/Zuege`: 15 × 5 Zellen, Standardauflösung.
- `Sprites/Kompakt`: 9 × 3 Zellen für kleinere Fenster.
- `Sprites/Mikro`: 6 × 3 Zellen für lange Formationen oder sehr wenig Platz. Die beiden Wagenklassen und das Restaurant teilen sich `Wagen.txt`. Der Renderer weist die Farben pro Wagen zu.
- `Sprites/Umgebung`: Pixel-Logo, Titelbild und Szenenbilder.
- `Sprites/Produkte`: Pixel-Icons für Verbesserungen.
- `Themes/Standard.json`: RGB-Farben.
- `Animationen/Kampf.xml` und `Kampf.xsd` beschreiben und prüfen Bewegungen, Effekte und Dauer für beide Pixelmodi.

Masken: `.` transparent, `D` Dach, `B` Wagenfarbe, `W` Fenster, `R` Streifen, `K` Räder, `H` Heilung, `X` Schaden, `S` Schiene, `M/N` Landschaft, `P` Bahnsteig, `Y` Gold. Keine ASCII-Zeichnungen und keine externen Renderer. Bei einem Host ohne Farbe bleiben Pixelumrisse und beschriftete Werte sichtbar. `SBB_JRPG_ANIMATIONS=0` deaktiviert Bewegung.


## Shop-Icons

Die internen Shop-IDs werden in `VisualDaten.ps1` den folgenden Masken zugeordnet.

| Datei | Artikel |
|---|---|
| Doppelstockwagen.txt | Doppelstock |
| Billetkontrolle.txt | Billetgültigkeit |
| BahnhofJoker.txt | Bahnhof-Joker |
| ZugEvolution.txt | Zug-Evolution |
| Traktionsantrieb.txt | Traktionsantrieb |

Die Detailvarianten liegen unter `Detail/Produkte/`. Jede Zeile einer Maske ist Bildinhalt.
Kommentare zur Zuordnung gehören in die Dokumentation oder in den Lader.
