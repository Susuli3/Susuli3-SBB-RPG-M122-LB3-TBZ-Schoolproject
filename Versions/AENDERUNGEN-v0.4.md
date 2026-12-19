# SBB JRPG v0.4 – UI-Korrekturen (offizielle v0.3 als Grundlage)

## Behoben

1. `Neue Route` zeigt im Log und als Rückmeldung die tatsächlich benutzte Quelle.
   `Get-Route` unterscheidet beim Offline-Start zwischen bewusstem Offline-Modus
   und API-Fallback und speichert diese Unterscheidung im vorhandenen `Source`-Feld.
2. `Zugstatus und Strecke` zeigt dieselben eindeutigen Kurzbezeichnungen.
3. Depot-Optionen `[1]`–`[A]` nutzen die einheitliche private Hilfsfunktion
   `Show-DepotOption`, statt handgepflegte Leerschläge.
4. Beim Depot werden bereits maximale bzw. freigeschaltete Upgrades direkt gekennzeichnet.
5. Personen-Item-Optionen `[S]` und `[V]` verwenden `Show-MenuOption`.
6. Der Selbsttest prüft die Quellbezeichnungen einschließlich alter Offline-Saves.
7. README und START-HIER nennen die offizielle v0.3 als Grundlage.

## Unverändert

- Kampfberechnungen, Kosten, Gegenstände, Zufall, Autosave/Backups und Zugentwicklung
- Sieben Module, sieben Standard-Manifeste und sechs Datentabellen
- JSON-Schema-Version 1 (Source bleibt ein String wie zuvor)
- CLI-Befehle `-NewGame`, `-Offline`, `-SelfTest`, `-Demo`
- Keine Emojis in Spieltext oder Code

## Bekannte Grenze

Die API-Auslastung wird in der bestehenden Implementierung noch aus
`journey.capacity2nd` abgeleitet. Das ist **nicht zuverlässig als
Auslastungsstufe belegt**; die Spielregel wurde in dieser UI-Korrektur
nicht stillschweigend verändert. Ebenso sind Live-Gegnerformationen experimentell.

## Testen

```powershell
.\SBB-JRPG-Tests.ps1 -SelfTest
.\SBB-JRPG-Tests.ps1 -Demo
.\SBB-JRPG-Main.ps1 -Offline -NewGame
```

Die Quelltexte sind unsigniert. Die bisherigen v0.3-Dateien als Rollback behalten.
