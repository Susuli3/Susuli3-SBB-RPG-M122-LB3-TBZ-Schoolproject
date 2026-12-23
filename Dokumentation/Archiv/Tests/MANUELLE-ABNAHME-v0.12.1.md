# Abnahme: automatischer PowerShell-Start

In Windows PowerShell 5.1 im Projektordner ausfuehren:

```powershell
$PSVersionTable.PSVersion
.\SBB-JRPG-Tests.ps1 -Demo
$LASTEXITCODE
.\SBB-JRPG-Tests.ps1 -SelfTest
$LASTEXITCODE
.\SBB-JRPG-Main.ps1 -Offline
```

- Startmeldung erscheint einmal; Demo/Selbsttest laufen in PS7.6+.
- Nach Spielende bleibt die urspruengliche PowerShell-Sitzung 5.1.
- `-SavePath` mit Leerzeichen und Umlauten mit einem separaten Testpfad pruefen.
- `-Offline:$false` / `-Demo:$false` werden als boolesche Schalter weitergegeben.
- Direkter Aufruf in PS7.6+ darf keinen Kindprozess starten.
- Ohne geeignete PS7-Installation: klare Meldung und Exitcode 1.
- Wenn die Execution Policy den Einstieg selbst blockiert, muss der Anwender
  seine vertrauenswuerdigen Projektdateien gemaess seiner Policy freigeben.

Status: statische Archivpruefung, keine native PowerShell-Ausfuehrung.
