# Experimentelle CUI-Vorschau (Basis v0.16)

Start im interaktiven ANSI-Terminal mit PowerShell 7.6:

```powershell
.\SBB-JRPG-Tests.ps1 -VisualDemo
```

Die Vorschau benutzt Beispieldaten, keinen Spielstand und keine Spielregeln. Der normale Spieleinstieg sowie `-Demo` und `-SelfTest` bleiben unverändert. Das Terminal möglichst maximieren. Mindestgrösse: ungefähr 80 x 26 Zeichen. Bei grösseren Fenstern werden weitere Wagen dargestellt. Die Schriftgrösse wird weiterhin durch das Terminal bestimmt.

- 1: Angriffsanimation und HP-Übergang
- 4: Heilungsanimation und HP-Übergang
- D: Darstellung eines entgleisten Wagens umschalten
- R: Vorschau zurücksetzen
- Q: Vorschau verlassen

`CUI/Framebuffer.cs` enthält ausschliesslich ein Zeichenraster, RGB-Ausgabe und den Vergleich der Zeilen. `CUI/KampfVorschau.ps1` enthält Layout und Beispielsteuerung. `CUI/VisualAssets.ps1` lädt die getrennten Ressourcen unter `Assets/`. PowerShell lädt den C#-Quellcode mit `Add-Type` im eigenen Prozess. Kein externer Download oder zweiter Interpreter erforderlich. Das Kompilieren kann durch lokale Sicherheitsrichtlinien verhindert werden. Nicht auf nativer PowerShell/.NET-Laufzeit geprüft.

Die Dateien unter `Assets/ASCII/Zuege/` bestehen aus jeweils fünf Zeilen mit 15 Zeichen (inklusive Leerzeichen). `Assets/Themes/Standard.json` verwaltet die RGB-Farbrollen. `Assets/Animationen/Kampf.json` definiert die Dauer und Bewegung der Demonstrationsanimationen. Keine ANSI-Steuersequenzen in den Textdateien.

Nächster Schritt nach erfolgreicher nativer Vorschau: Anbindung an echte Spielzustände und Ereignisse, weitere Bildschirme und Rückfall auf den bisherigen CUI-Renderer. Keine Migration des Hauptspiels in diesem Experiment.
