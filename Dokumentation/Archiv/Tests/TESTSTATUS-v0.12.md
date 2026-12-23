# v0.12 Teststatus (7. Dezember 2026)

## In der Buildumgebung erfolgreich ausgefuehrt
- ZIP-Baseline v0.11 entpackt und vollstaendig uebernommen.
- Vier statische PSD1-Datenobjekte mittels einer eingeschraenkten reinen Daten-Analyse
  nach JSON uebertragen und mit den Originalen auf exakte Wertegleichheit geprueft.
- Alle vier JSON-Schemas (Draft 2020-12) mit dem Python-jsonschema-Validator
  geprueft, alle Daten entsprechen ihrem Schema.
- Interne Python-Referenztests fuer 25 Spielregeln erfolgreich (25/25).
- Alle PS1/PSM1 besitzen genau einen UTF-8-BOM und verlangen PowerShell >=7.6.
- Alle acht Modulmanifeste verlangen die Core-Edition und 7.6.
- Keine Python-Testdateien im auszuliefernden Spielpaket.

## Noch NICHT in dieser Umgebung ausgefuehrt
- PowerShell 7.6: die echte Engine `pwsh` ist in dieser Umgebung nicht verfuegbar.
- `SBB-JRPG-Tests.ps1 -SelfTest` / `-Demo` sowie interaktive CUI in `pwsh`.
- Windows- und macOS-/Linux-spezifische Menue- und Save-Laufzeittests.

Die Python-Ergebnisse pruefen eine isolierte Referenz-Implementierung, nicht
PowerShell-Syntax oder dessen Laufzeitverhalten. Vor einem Release bitte die
native Abnahmeliste in MANUELLE-ABNAHME-v0.12.md ausfuehren.
