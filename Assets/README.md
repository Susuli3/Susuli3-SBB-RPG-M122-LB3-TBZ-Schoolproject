# Assets – v0.23

`Sprites/Detail/` spiegelt 35 Originalmasken in doppelter vertikaler Auflösung. Standardzüge wurden neu gestaltet; kleine Zugvarianten behalten ihre Silhouette. Produkt-Icons sind neu 8 × 8 Bildpunkte (8 × 4 Zellen), Szenen und Titel/Logo sind individuell verfeinert. Die klassische Grafik bleibt unverändert. Die ursprünglichen Masken bleiben als Fallback erhalten. `Sprites/Archiv/Terminal.txt` ist eine bewusst niedrig aufgelöste Werkstatt-OS-Grafik. Kein Bildformat oder externer Renderer erforderlich.

## Schweizer Weltkarte

`Karten/Schweiz.tmx` enthält zwei CSV-Schichten. `Karten/Farben.svg` zeigt die Kacheln im Editor. Die drei Rechtecke in `Karten/Schweizerkreuz.svg` liefern die Flagge. `Karten/Schweiz.txt` enthält das klassische Relief mit 120 × 48 Farbfeldern. `Karten/Palette.json` ordnet die Zeichen RGB-Farben zu. Änderungen am Relief beeinflussen weder die Strecken noch die Spielzeit. Die Bahnhöfe und Gleise stehen in `Module/Strecke/Daten/Schweiz.xml`.

PowerShell skaliert zuerst die Landschaft, legt die Gleise und danach die gewählte Route darüber. Bahnhofsschilder werden zuletzt auf freien Zellen platziert. Eine Terminalzelle zeigt zwei Farbfelder übereinander. Die Kartenpalette ist unabhängig vom Werkstattarchiv.

## Pixelgrafik (PS7)

- `Sprites/Zuege`: 15 × 5 Zellen, Standardauflösung.
- `Sprites/Kompakt`: 9 × 3 Zellen für kleinere Fenster.
- `Sprites/Mikro`: 6 × 3 Zellen für lange Formationen oder sehr wenig Platz.
- `Sprites/Umgebung`: Pixel-Logo, Titelbild und Szenenbilder.
- `Sprites/Produkte`: Pixel-Icons für Verbesserungen.
- `Themes/Standard.json`: RGB-Farben.
- `Animationen/Kampf.json`: Bewegungsabläufe, Pixel-Effekte und Dauer.

Masken: `.` transparent, `D` Dach, `B` Wagenfarbe, `W` Fenster, `R` Streifen, `K` Räder, `H` Heilung, `X` Schaden, `S` Schiene, `M/N` Landschaft, `P` Bahnsteig, `Y` Gold. Keine ASCII-Zeichnungen und keine externen Renderer. Bei einem Host ohne Farbe bleiben Pixelumrisse und beschriftete Werte sichtbar. `SBB_JRPG_ANIMATIONS=0` deaktiviert Bewegung.


## Shop-Icons

Numbered shop assets now have descriptive names; `VisualDaten.ps1` maps stable shop IDs to those names.

| File | Product |
|---|---|
| Doppelstockwagen.txt | Double deck conversion |
| Billetkontrolle.txt | Compliance / ticket inspection |
| BahnhofJoker.txt | Station actions |
| ZugEvolution.txt | Train evolution |
| Traktionsantrieb.txt | Traction upgrade |

Each matching file under `Detail/Produkte/` is the higher-resolution version. Pixel rows must remain free of comments because the renderer validates every row as image data. This table and loader mapping document their meaning.
