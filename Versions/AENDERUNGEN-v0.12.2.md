# v0.12.2 – Aufgeräumte Projektstruktur

Die Startdateien wurden zusammengefasst und verschoben, ohne Spielregeln zu ändern.

- `SBB-JRPG-Main.ps1` und `SBB-JRPG-Tests.ps1` bleiben die beiden öffentlichen Einstiege.
- `Module/System/PowerShellStart.ps1` übernimmt weiterhin den Laufzeitwechsel von 5.1/älterem PS7; die erlaubten Einstiegspfade werden relativ zum Projektordner aufgelöst.
- `Module/System/Initialisierung.ps1` übernimmt die UTF-8-Konsoleneinstellungen und die unveränderte Reihenfolge der acht Manifestimporte.
- Kein CMD-Starter. Keine Änderung der Modulversionen, Spielregeln oder des Save-Schemas.
- Der Offline-Demo-Ablauf bleibt identisch, die Versionsanzeige wurde aktualisiert.
- Die neue Ordnerstruktur wird im Selbsttest überprüft.

Native Abnahme: `Tests/MANUELLE-ABNAHME-v0.12.2.md`.
