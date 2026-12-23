# Teststatus v0.19

## Ausgeführte statische Prüfungen

- 107 PowerShell-Dateien: gültiges UTF-8 mit genau einem BOM.
- 20 JSON-Schema-/Datendateipaare mit Python jsonschema validiert.
- 8 Manifeste, 96 FileList-Pfade, 158 Funktionsnamen und 28 Kompatibilitätsaliase geprüft.
- 463 literale Sprachreferenzen und 123 literale Skriptpfade geprüft.
- 130 Dateien aus Assets, Handbuch, Sprache und statischen Spieldaten bytegleich zu v0.18.1.
- Vier Quelltext-Invarianten der Phasenübergänge geprüft.

## Noch auszuführen

PowerShell ist im Build-System nicht installiert. Es wurde weder der native PowerShell-Parser noch die Spielsuite, Pester oder PSScriptAnalyzer ausgeführt. Die neuen Tests in `Tests/Kampfphasen.ps1` gehören zur nativen Suite. Bitte `SBB-JRPG-Tests.ps1 -SelfTest` und `-Demo` auf einem PowerShell-7.6-System ausführen. Danach einen neuen und einen bestehenden Spielstand prüfen.

Statische Vergleiche sind keine Laufzeit- oder Abnahmetests. Die Migration älterer mitten im Zug gespeicherter Spielstände kann nicht nachträglich erkennen, ob die Spieleraktion bereits ausgeführt wurde.
