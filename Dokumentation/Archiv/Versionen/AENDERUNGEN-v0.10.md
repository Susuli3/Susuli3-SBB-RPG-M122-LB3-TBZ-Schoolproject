# SBB JRPG v0.10 - Wirtschaft und Kampfstrategie

Ausgangsversion: v0.9. Dies ist eine große Spielmechanik-Version, kein
reines UI-Refactoring. Es gelten dieselben Save-Grundstruktur und die
bestehenden Fahrplan-Snapshots.

## Eingeführt

1. Eigenes PowerShell-Modul `Wirtschaft` mit konventionellem Manifest,
   aufgeteilt in `Markt.ps1`, `Auftraege.ps1` und `Kampfabrechnung.ps1`.
2. Dynamische Warenpreise, Lieferbestand, automatische Markterholung,
   seltene Marktbeute mit Pechschutz und Verkauf eingelagerter Wagen.
3. Lieferanten-Aufträge mit überprüfbaren Zielen und begrenzten
   Einkaufsvergünstigungen; gespeichert im Spielstand.
4. Reputation, Regionalstatus, Bosskämpfe, neue Upgrade-Stufen und
   spürbare Zug-Evolutionen. Keine Weltkarte.
5. Klassenabhängige Wagenfähigkeiten mit prozentualen Passagierkosten:
   VIP-Umklassierung und Klassenchaos mit persistenten Verstössen.
6. Neu gemischte zufällige Schwarzfahrer in jeder neuen Runde. Inspektion
   einmal zwischen zwei Halten mit CHF pro ausgeworfener Person und
   prozentual begrenzter Busse. Normaler HP-Schaden unverändert.
7. Leistungsgerechte dynamische Sieg-/Niederlagen-Abrechnung mit
   Level-/Stärke-/HP-/Fähigkeits-/Bahnhof-Komponenten.
8. Regressionstests in `Tests/WirtschaftUndFaehigkeiten.ps1`, samt
   aktualisierten Rewards-/Manifest-Tests.

## Migration von v0.9

Neue `Economy`, `Reputation`, `Region`, Fähigkeitszähler und
`Battle.Performance` werden bei alten Saves ergänzt.
Alte gekaufte Personengruppen werden einmalig zu ihren bisherigen
Kaufpreisen erstattet (12/15 CHF). Die Eigenschaft
`LegacyPassengerItemsRefunded` verhindert weitere Erstattungen.

## Bewusst nicht geändert

- Windows PowerShell 5.1; chcp 65001; UTF-8 mit BOM.
- Der native CUI-Fallback, die bestehenden Menükonzepte und der Depot-Hub.
- API-first / Offline-Fallback und gespeicherte Fahrplan-Snapshots.
- Zug-Builder, individuelle Wagen-HP und die zweistufige Reparatur.
- JSON-Version `1` und drei Backup-Stufen.
- Keine Emojis in Spielskripten oder UI-Texten.

## Testen

```powershell
.\SBB-JRPG-Tests.ps1 -SelfTest
.\SBB-JRPG-Tests.ps1 -Demo
.\SBB-JRPG-Main.ps1 -Offline -NewGame
```

Die Spielabläufe und Werte müssen unter Windows PowerShell 5.1 zusätzlich
praktisch geprüft werden. Das ZIP ist unsigned.
