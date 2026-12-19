# v0.12 - PowerShell 7.6 LTS und Datenmodernisierung

## Lieferumfang
- Vollstaendiges PowerShell-Spiel, kein Patch. Windows, Linux und macOS fuer die CUI vorgesehen.
- PowerShell 7.6 oder neuer wird vorausgesetzt (`#requires -Version 7.6`).
- Acht Modulmanifeste verlangen nun PowerShell Core 7.6 und haben die Versionsnummer 0.12.0.
- Statische Wagen-, Zugtypen-, Personen- und Depot-Upgrade-Daten wurden aus PSD1
  in JSON uebernommen, ohne die bestehenden Werte zu veraendern.
- JSON-Schemas und der gemeinsame, pruefende Datenlader schlagen bei falschen
  Datentypen und fehlenden Pflichtfeldern kontrolliert fehl.
- Komplexe PowerShell-eigene Wirtschafts- und Streckentabellen bleiben bewusst PSD1.
- `Speichern` verwendet weiterhin PSCustomObject und Save-`Version = 1`.
  Windows nutzt File.Replace, Unix unter .NET 10 ein gleichordneriges Move-Overwrite.
- Der CUI-Renderer kann mit `$PSStyle` Menues und Ueberschriften faerben, bietet
  aber eine rein textbasierte Fallback-Darstellung (`NO_COLOR=1`).
- `-Demo` demonstriert weiterhin die echten v0.10/v0.11-Spielregeln, keine Python-Nachbildung.
- `-SelfTest` prueft zusaetzlich die 7.6-Laufzeit, JSON-Schemas und Altwerte.
- `Start-SBB-JRPG.cmd` startet auf Windows die neue `pwsh.exe` statt `powershell.exe`.

## Nicht veraendert
- Keine neuen Story-/Moralsysteme, Boss- oder Kampfformeln.
- Keine neue Abhaengigkeit zu Online-APIs oder Python.
- Keine GUI (WPF bleibt Zukunftsthema, nur Windows).
- Alte Saves koennen weiterhin geladen werden; eine separate Sicherung vor
  der ersten Benutzung ist trotzdem angeraten.

## Teststatus
- Programmgesteuerte statische Validierung der Quellen und Datendateien.
- Native Ausfuehrung mit PowerShell 7.6 und plattformuebergreifende manuelle
  Abnahme sind noch erforderlich, falls `pwsh` in der Entwicklungsumgebung fehlt.
