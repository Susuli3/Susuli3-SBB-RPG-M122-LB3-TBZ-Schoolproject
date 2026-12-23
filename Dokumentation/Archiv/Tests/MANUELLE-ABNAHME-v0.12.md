# v0.12: Manuelle PowerShell-7.6-Abnahme

1. `pwsh -v`: PowerShell >= 7.6.0 bestaetigen.
2. `pwsh -NoProfile -File ./SBB-JRPG-Tests.ps1 -SelfTest`: keine Fehler,
   insbesondere alle Modulimporte, JSON-Schemas, Speicher- und Alt-Save-Tests.
3. `pwsh -NoProfile -File ./SBB-JRPG-Tests.ps1 -Demo`: 7 Abschnitte,
   keine Eingaben, keine Netzwerkabfragen. Statuscode 0.
4. `pwsh -NoProfile -File ./SBB-JRPG-Main.ps1 -Offline`: Spielstand anlegen,
   Tutorial, Depot, Shop, Fahrten und Kampf testen. Mit Umlauten.
5. Zwei Male speichern, Anwendung schliessen, Save wieder laden, kontrollieren,
   ob Geld, Zug, Shop-Nachfrage und Fortschritt erhalten sind.
6. Vorhandenen v0.11-Save nach *separatem Backup* laden und ohne Datenverlust
   speichern. Backups `backup1`/`backup2`/`backup3` kontrollieren.
7. Menuedarstellung mit `NO_COLOR=1` sowie `SBB_JRPG_ANIMATIONS=0` testen.
8. Auf Linux/macOS auf Dateinamen-Grossschreibung achten und Unix-Save-Rotation
   erneut ausfuehren. WPF ist nicht plattformuebergreifend.
9. Auf Windows nur `pwsh.exe` verwenden, nicht `powershell.exe`.
