# SBB JRPG v1.5.2 - Anzeige / Raster korrigiert

Diese Version basiert auf v1.5.1 und veraendert keine Kampf-, Shop-,
Strecken- oder Speicherregeln. Sie korrigiert ausschliesslich Ausgabe,
Tests und die Formatierungsfunktionen im Anzeige-Modul sowie
zwei sichtbare Depot-Beschreibungen.

## Ursachen und Korrekturen

1. Der Selftest nutzte `-like '    [1]*'`. In PowerShell sind `[1]`
   Wildcard-Zeichenklassen, kein Text `[1]`. Der Test nutzte daher
   faelschlich ein Muster, das fuer eine korrekte `[1]`-Zeile nicht passt.
   Jetzt wird `StartsWith('    [1]')` verwendet.
2. Wagenzeilen wurden einzeln durch `Format-InlineFields` geschickt.
   Nun berechnet `Format-AlignedRows` die Breiten ueber alle Wagenzeilen.
3. Alle Depot-Kategorien nutzen gemeinsam ausgemessene Artikel- und
   Preisspalten. Langtexte werden umgebrochen, nie gekuerzt.
   Schueler- und VIP-Gruppen lesen ihre vollstaendige Erklaerung aus
   derselben Datentabelle wie das Kampf-Inventar.
4. Die kompakte Wagenliste im Depot und die detaillierte Anzeige im
   Zugstatus sind wieder klar getrennt. Keine neuen Tabellenkoepfe.
5. Lange allgemeine Menueoptionen werden mit einem einheitlichen
   Einzug umgebrochen.
6. Neue Selftests pruefen Wagenpositionen, kleine Fenster und
   Beschreibungen ueber verschiedene Shop-Kategorien hinweg.

## Nach dem Entpacken

```powershell
.\SBB-JRPG-Tests.ps1 -SelfTest
.\SBB-JRPG-Tests.ps1 -Demo
.\SBB-JRPG-Main.ps1 -Offline -NewGame
```

Die Tests laufen auf einer Offline-Strecke. Echte API-Erreichbarkeit
ist damit nicht nachgewiesen.

## Verifikation

Vor dem Release wurden die PowerShell-Quellen auf Syntaxstruktur,
Modulexporte, Dateiverweise und Aenderungen ausserhalb der Anzeige
geprueft. Ein PowerShell-5.1-Lauf auf Windows ist trotzdem erforderlich.
