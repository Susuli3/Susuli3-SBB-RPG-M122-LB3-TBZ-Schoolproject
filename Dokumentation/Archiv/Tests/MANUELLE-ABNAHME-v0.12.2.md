# Abnahme v0.12.2 – Startstruktur

In Windows PowerShell 5.1 und in PowerShell 7.6+ jeweils im Projektordner ausführen:

```powershell
$PSVersionTable.PSVersion
.\SBB-JRPG-Tests.ps1 -SelfTest
$LASTEXITCODE
.\SBB-JRPG-Tests.ps1 -Demo
$LASTEXITCODE
.\SBB-JRPG-Main.ps1 -Offline
```

- In 5.1 erfolgt der automatische Wechsel genau einmal; PS7.6+ startet direkt.
- Die Tests laufen ohne Eingaben; die Demo zeigt weiterhin alle sieben Abschnitte.
- Einen eigenen Testpfad mit Leerzeichen/Umlauten für `-SavePath` prüfen.
- Ohne PS7.6+ muss eine verständliche Installationsmeldung erscheinen.
- Das Spiel aus einem anderen Arbeitsordner über einen absoluten Einstiegspfad starten.
- Linux/macOS: `pwsh -NoProfile -File ./SBB-JRPG-Tests.ps1 -SelfTest` sowie `-Demo` und Spieleinstieg prüfen.
- Bei signierten Releases die geänderten Dateien erneut signieren. Die Execution Policy wird nicht verändert.

Status: Struktur- und Archivprüfungen durchgeführt. Native PowerShell-Ausführung nicht verfügbar und deshalb noch nicht geprüft.
