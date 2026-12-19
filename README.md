# SBB JRPG v0.19.4 – Sichtbarer Auswahlfokus

Ein rundenbasiertes Eisenbahn-JRPG mit farbiger Pixel-CUI. Die Spiellogik und die Darstellung bleiben vollständig in PowerShell 7.6 LTS.

## Starten

```powershell
.\SBB-JRPG-Main.ps1
.\SBB-JRPG-Main.ps1 -Offline -Windowed
.\SBB-JRPG-Tests.ps1 -SelfTest
.\SBB-JRPG-Tests.ps1 -Demo
.\SBB-JRPG-Tests.ps1 -VisualDemo
```

Bei Start aus Windows PowerShell 5.1 wechseln die beiden Einstiegsskripte automatisch zu einer installierten PowerShell 7.6 oder neuer. Sie installieren keine Software und ändern die Execution Policy nicht. Unter Linux/macOS: `pwsh -NoProfile -File ./SBB-JRPG-Main.ps1 -Offline`.

## Spielen

Spielstand auswählen oder anlegen. Im Depot den dreiteiligen Einstieg lesen, den Zug zusammenstellen und bei Bedarf den kostenlosen Service verwenden. Anschliessend eine Fahrt beginnen. Im Kampf mit den Pfeiltasten Aktionen auswählen und mit Enter oder Leertaste bestätigen. Esc öffnet die Pause oder führt zurück. Rückzug erfordert eine Bestätigung. Für weitere Informationen: `Handbuch/` oder die Menüoption Spielhandbuch. Der Shop zeigt das gesamte Sortiment; gekaufte Wagen müssen im Builder montiert werden.

## Technische Orientierung

| Ordner | Zweck |
| --- | --- |
| Module/Kampf/Ablauf | Auswahl, Aktionsresultat, persistierte Kampfphasen und Steuerung |
| Module/Kampf/Regeln | Kampfmechaniken und Abrechnung |
| Module/Depot/Shop | Shopdarstellung und getrennte Kaufregeln |
| Module/Speicher | JSON-Spielstände, Migration und atomarer Austausch |
| Assets | Pixel-Sprites, Farben, Animationen |
| Handbuch | Markdown-Bücher und JSON-Navigation |
| Sprache | Allgemeine Texte und Schema-Dateien |
| Tests | Native Selbsttests, Demo und optionale Entwicklerprüfungen |

Die acht Modulmanifeste bilden weiterhin die öffentlichen Schnittstellen. Die neuen Funktionsnamen verwenden die Verb-Noun-Konvention. Umbenannte öffentliche Kommandos besitzen Kompatibilitätsaliase. Details: `CODE-GUIDE.md` und `Versions/v0.19-Code-Professionalisierung.md`.

## Spielstände und Tests

Das JSON-Feld `Version` bleibt 1. Neue Kämpfe speichern zusätzlich `Battle.Phase`. Alte Saves werden ohne Verlust bestehender Werte ergänzt; bei einem alten, mitten im Zug gespeicherten Kampf kann die bereits erfolgte Aktion nicht sicher erkannt werden. Vor dem Austausch des Projektordners die Spielstände und Backups separat sichern. Nach Änderungen die eigene Release-Signierung erneut ausführen.

Native Tests benötigen keine Add-ons. Optionale Entwicklerwerkzeuge siehe `Tests/ENTWICKLUNG.md`. Der Release enthält keine Python- oder C#-Dateien. `NO_COLOR=1` und `SBB_JRPG_ANIMATIONS=0` deaktivieren Farben bzw. Animationen. Terminalgrösse und Vollbild hängen vom Host ab.

Historische README-Version: `Versions/README-v0.18.1.md`.

## v0.19.1 – Tastatursteuerung

Pfeiltasten, Enter/Leertaste, Esc. Die Fokuszeile zeigt die gewählte Aktion auch bei gescrollten Ansichten. Grosse Züge werden bevorzugt umgebrochen statt verkleinert. Bei umgeleiteten Konsolen bleibt die Texteingabe erhalten.

## v0.19.2 – Beenden

Esc im Hauptmenü und Spiel beenden öffnen dieselbe Sicherheitsabfrage. Nein ist vorausgewählt. Nur Ja beendet das Spiel; Esc bricht die Abfrage ab.

## Auswahlrahmen

Der aktive Menüpunkt hat einen cyanfarbenen Doppelrahmen und einen Pfeil im Inneren. Bei langen Seiten folgt das Sichtfenster der Auswahl. Nach einer Änderung der Fenstergrösse gilt bis zum nächsten Bildschirmaufbau die Fusszeile als Auswahlhilfe.
