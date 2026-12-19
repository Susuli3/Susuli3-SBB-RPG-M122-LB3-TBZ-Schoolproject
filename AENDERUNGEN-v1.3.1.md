# v1.3.1 — Konventionelle Manifestnamen

Diese kleine Unterversion basiert direkt auf v1.3 (Datentabellen-Preview).

- Die sieben Modulmanifeste heissen wieder `Zug.psd1`, `Anzeige.psd1`,
  `Speicher.psd1`, `Strecke.psd1`, `Regeln.psd1`, `Ablauf.psd1` und `Depot.psd1`.
- Jedes Modulmanifest liegt weiterhin neben der gleichnamigen `.psm1`.
- Die sechs Spieldaten-`.psd1` bleiben in den `Daten/`-Ordnern.
- Der Router, die Modul-Abhaengigkeiten, `FileList`, die Selbsttests und
  die Dokumentation verwenden die konventionellen Manifestnamen.
- **Keine beabsichtigten Spielregel-, Statistik-, API-, Speicher- oder UI-Aenderungen.**
- Der Build ist unsigniert. Die Windows-PowerShell-5.1-Selbsttests sind noch auszufuehren.

Test im Ordner `SBB-JRPG`:

```powershell
.\SBB-JRPG-Tests.ps1 -SelfTest
.\SBB-JRPG-Tests.ps1 -Demo
```
