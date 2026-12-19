# v0.14 – Prüfstatus

Basis: vollständiges Projekt v0.13.2 (Handbuchbibliothek).

## In der Buildumgebung ausgeführt

- Sieben JSON-Dateien gegen ihre jeweiligen JSON-Schemas validiert (Python/jsonschema).
- Alle 50 Handbuchknoten und 14 Kontexte mit der ursprünglichen Ressource verglichen; Inhalte, Kinder-Reihenfolge und Kontexte stimmen überein.
- Alle allgemeinen Sprachwerte unverändert; 11 vorhandene statische Spieldatendateien byteidentisch.
- 405 Prüfungen in einem unabhängigen Python-Navigationsmodell über 58 erreichbare Pfade bestanden.
- 25 bestehende Python-Referenztests für ausgewählte Wirtschafts- und Kampfregeln bestanden, mit den aktuellen Spieldaten. Das Modell führt keine PowerShell-Funktionen aus.
- 186 ursprüngliche Funktionsdeklarationen vorhanden; acht öffentliche Manifest-Exportlisten unverändert. Dateilisten, 105 statische Ladepfade und 507 literale Textreferenzen geprüft.

## Noch auf PowerShell 7.6 ausführen

Die Buildumgebung besitzt kein `pwsh`. Die native Regression, der PowerShell-Parser, die Modulinitialisierung und die CUI sind deshalb noch nicht zur Laufzeit geprüft. Die Python-Prüfungen ersetzen diese Abnahme nicht.

```powershell
.\SBB-JRPG-Tests.ps1 -SelfTest
.\SBB-JRPG-Tests.ps1 -Demo
.\SBB-JRPG-Main.ps1 -Offline
```

Manuell: Neues Spiel starten, vorhandenen (gesicherten) Spielstand laden, Depot/Builder/Shop öffnen, Kampf starten, `[H]` im Kampf und im Depot aufrufen, `[0]` zurück und `[Q]` direkt schliessen. In beiden Büchern das gemeinsame Kapitel Niederlage prüfen. Anschliessend unter Windows PowerShell 5.1 den automatischen Wechsel testen. Signierte Releases mit dem bestehenden Buildskript neu erstellen.

Hinweis: Keine neuen Spielmechaniken. Die grossen Shop- und Kampf-Ablaufschleifen bleiben bewusst zusammenhängend; eine tiefere Zerlegung der zustandsändernden Logik sollte nach nativer Abnahme separat erfolgen.
