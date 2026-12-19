# SBB JRPG v0.2 — Vereinfachung ohne Gameplay-Änderungen

**Basis:** v0.1 mit sieben echten Modulen und sieben Manifesten.

## Änderungen
- Die `.psd1`-Manifeste sind die einzige Quelle für öffentliche Funktionen.
- Doppelte Exportlisten aus `.psm1` entfernt. Die Module laden weiterhin dieselben Unterdateien und Abhängigkeiten.
- 22 interne `.ps1`-Dateien enthalten weiterhin dieselben Funktionskörper; nur redundante Kopftexte wurden gekürzt.
- Main und Tests speichern ihre eigene Save-Pfad-Kopie nicht mehr als `$script:SaveFile`; das Speichermodul bekommt den Pfad wie bisher über `Set-SaveFile`.
- Selbsttests vergleichen Modulversionen dynamisch mit `Test-ModuleManifest` statt mit einer festen Zeichenfolge.
- Modulversionen: 1.1.0; GUIDs und öffentliche Funktionsnamen unverändert.
- Dokumentation auf die vereinfachte Struktur aktualisiert.

## Bewusst unverändert
- Alle Spielmechaniken, Kampfregeln und Depot-Preise.
- API-First / Offline-Fallback und die explizite Offline-Route.
- Save-Format, Speicher-Backups und `ReturnToDepot`.
- `-SelfTest`, `-Demo`, `-NewGame`, `-Offline` und andere Launcher-Parameter.

## Tests und Rollback

```powershell
.\SBB-JRPG-Tests.ps1 -SelfTest
.\SBB-JRPG-Tests.ps1 -Demo
.\SBB-JRPG-Main.ps1 -Offline -NewGame
```

Die ZIP wurde statisch validiert. Ein PowerShell-5.1-Interpreter war hier nicht verfügbar; bitte unter Windows testen.
Als Rollback gilt die unveränderte v0.1 (`SBB-JRPG-ModuleManifests-v0.1.zip`).

## Signaturen

Die Quelle dieser Version ist **unsigniert**. Authenticode-Signaturen aus v0.1 wären durch Änderungen ungültig und müssen beim Erstellen einer Release-Kopie erneuert werden.
