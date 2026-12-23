# SBB JRPG v0.6.2 – Verständlichere Regressionstests

**Grundlage:** Offizielle v0.6.1 mit reparierter Save-Ersetzung.

## Änderungen

- `Tests/Regression.ps1`: Die Überschrift lautet `REGRESSIONSTESTS V0.6.2`.
- Die Tests kündigen absichtlich verursachte JSON-Lesefehler mit `[TEST]` an.
- Die erwartete Warnung beim Speichern nach einer Wiederherstellung wird
  unmittelbar vorher gekennzeichnet.
- Das Laden aus einem Backup bei fehlender Hauptdatei wird als Testschritt
  angekündigt.
- Die Testbedingungen, Testdaten, Assertions und Fehlerbehandlung bleiben
  inhaltlich unverändert. Echte Fehler werden weiterhin gemeldet.
- `README.md` und `CHANGELOG.md` nennen die neue Version.

## Unverändert

Spielmechaniken, Module, Daten, API-Logik, Anzeige, Save-Schema und
Speicheralgorithmus sind identisch zu v0.6.1.

## Prüfen

```powershell
.\SBB-JRPG-Tests.ps1 -SelfTest
.\SBB-JRPG-Tests.ps1 -Demo
```

Die während der Selbsttests absichtlich ausgelösten Fehlermeldungen bleiben
sichtbar, sind aber nun klar gekennzeichnet. Die Windows-PowerShell-5.1-Tests
müssen auf dem Zielsystem ausgeführt werden.
