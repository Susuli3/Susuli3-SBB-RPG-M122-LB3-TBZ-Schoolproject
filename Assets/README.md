# Visuelle Ressourcen (PS7)

- `ASCII/Zuege/`: fünfzeilige Textzeichnungen für Terminals ohne RGB.
- `Sprites/Zuege/`: fünfzeilige Farbmasken, jeweils 15 Zeichen breit. `.` = transparent, `D` = Dach, `B` = Wagenfarbe, `W` = Fenster, `R` = roter Streifen, `K` = Räder, `H` = Restaurantakzent, `X` = Schaden. Eine Zelle entspricht einem Unicode-Block im Farbmodus.
- `ASCII/Kompakt/` und `Sprites/Kompakt/`: dreizeilige Zeichnungen, 9 Zellen breit, gleiche Farbsymbole.
- `ASCII/Umgebung/Titel.txt`: Titelzeichnung.
- `Themes/Standard.json`: RGB-Farben als `#RRGGBB`.
- `Animationen/Kampf.json`: Dauer und Bewegung je Rückmeldung; keine Spielregeln.

Alle Assets werden von `Module/Anzeige/Konsole/VisualDaten.ps1` geladen. Keine DLL, keine eigene C#-Datei und kein Installationsschritt. `NO_COLOR=1` oder `SBB_JRPG_NO_COLOR=1` schaltet die Farbmasken ab; ASCII bleibt lesbar. `SBB_JRPG_ANIMATIONS=0` schaltet Bewegung ab.
