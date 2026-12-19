# SBB JRPG v0.11 - Benutzerfreundlichkeit der nativen CUI

**Umfang:** Nur Bedienbarkeit, Einführung, Anzeigen und Demo; keine
neuen Gameplay-Systeme und keine Änderung der Kampf-/Wirtschaftsformeln.

## Geändert

- Depot-Hauptmenü mit wenigen Hauptaufgaben und kompakten Zugwerten.
- Weitere Statistiken und Inventar hinter einer eigenen Informationsseite.
- Shop mit Kategorien Wagen / Upgrades / Markt / Verträge.
- Erststart-Einführung mit drei kurzen Schritten, überspringbar.
- Kontextbezogene `[H]`-Hilfe und Erklärungen zu Items vs. Fähigkeiten.
- Kampf: Grundaktionen sofort, Sonderaktionen in `[A]`, HP-Balken.
- Kurze optionale Console-Animation; im umgeleiteten Host automatisch aus.
- `-Demo` zeigt aktuelle v0.10-Regeln und prüft erwartete Resultate.
- `Tests/Benutzerfreundlichkeit.ps1` erweitert die PowerShell-Regressionsprüfungen.
- Save-Migration: nur `TutorialSeen` neu; `Version = 1` bleibt bestehen.

## Abnahme

SBB-JRPG-Tests.ps1 -SelfTest und -Demo auf Windows PowerShell 5.1 ausführen.
Manuelle Checkliste: `Tests/MANUELLE-ABNAHME-v0.11.md`.
Diese Version ist **eine Vorabversion**, nicht das v1.0-Release.
