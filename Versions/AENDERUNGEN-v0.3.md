# SBB JRPG v0.3 – Datentabellen und konventionelle Modulmanifeste

Diese Version ist die **offizielle v0.3** und die Grundlage der späteren Versionen.

- Sieben richtige PowerShell-Module mit je einem gleichnamigen Modulmanifest
  (`Zug.psd1` neben `Zug.psm1`, usw.).
- Sechs Datentabellen in den jeweiligen `Daten/`-Ordnern: Wagenarten,
  Zugentwicklungen, Personengruppen, Offline-Strecke, Gegnerformationen
  und Depot-Upgrades.
- Spiellogik bleibt in den gut kommentierten `.ps1`-Dateien.
- Keine beabsichtigte Änderung der Kampfregeln, Preise, Saves,
  API-Fallback-Mechanik oder Startbefehle.
- Die ausgelieferten Dateien sind unsigniert.

Test:

```powershell
.\SBB-JRPG-Tests.ps1 -SelfTest
.\SBB-JRPG-Tests.ps1 -Demo
```
