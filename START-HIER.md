# SBB JRPG v1.5.2 – Hier anfangen

**Es gibt keine neuen Tabellenkoepfe.** Die Ausgaben sehen aus wie die
bekannten Menues, mit berechneten Leerzeichen und Zeilenumbruechen.

- Die Layout-Helfer stehen in `Module/Anzeige/Raster.ps1`.
- `Show-DepotTrainSummary` und `Show-WagonGrid` stehen in `Zuganzeigen.ps1`.
- Die drei Depot-Kategorien verwenden dieselben Spaltenbreiten.
- Lange Texte werden nicht gekuerzt; im schmalen Fenster erscheinen sie
  auf mehreren Zeilen.

**Zuerst testen:**

```powershell
.\SBB-JRPG-Tests.ps1 -SelfTest
.\SBB-JRPG-Tests.ps1 -Demo
```

Danach den Depot im Spiel ansehen. Bei Fehlern die Meldung und die
Fensterbreite mitgeben. Dieses Paket wurde strukturell geprueft, aber nicht
unter Windows PowerShell 5.1 ausgefuehrt.

---

## Hintergrund – v1.4 und die Datentabellen

### Grundlagen aus v1.4

Diese Version setzt die **offizielle v1.3** fort. Sie verbessert Menüs und die
Anzeige der API-/Offline-Quelle; Spielregeln und JSON-Schema bleiben erhalten.
Teste sie zuerst in einem **separaten Ordner**.

## Die vier Arten von Dateien

| Datei | Aufgabe | Beispiel |
|---|---|---|
| `Zug.psd1` (neben `Zug.psm1`) | **Modulmanifest**: Version, Metadaten, Exporte | `Module/Zug/Zug.psd1` |
| `*.psm1` | Laedt die internen Skripte und Datentabellen | `Zug.psm1` |
| `Daten/*.psd1` | **Nur Werte**: Zug-, Wagen-, Item- oder Streckenvorlagen | `Wagentypen.psd1` |
| `*.ps1` | Regeln, Abläufe, Menüs und Tests | `Wagen.ps1` |

Eine `*.psd1`-Datei kann entweder **Manifest** oder **Datentabelle** sein.
Der Name und der Ordner machen den Unterschied sofort sichtbar.

**Konvention:** `Zug.psd1` und `Zug.psm1` tragen denselben Namen und liegen
nebeneinander. Die **Spieldaten** liegen dagegen ausschliesslich in `Daten/`.
So ist sofort erkennbar, ob eine `.psd1` ein Modulmanifest oder eine Datentabelle ist.

## Die sechs neuen Datentabellen

- `Zug/Daten/Wagentypen.psd1`: Kapazitaet, HP/Angriff pro Person, Wagenpreise.
- `Zug/Daten/Zugtypen.psd1`: S → IR → IC, Preise und Bezeichnungen.
- `Zug/Daten/Personengruppen.psd1`: Schueler/VIP, Mengen, Preise, Beschreibungen.
- `Strecke/Daten/OfflineStrecken.psd1`: die **drei bisherigen Etappen**.
- `Strecke/Daten/Gegnerformationen.psd1`: simulierte Wagenkombinationen.
- `Depot/Daten/Upgrades.psd1`: Preise fuer Doppelstock, Compliance und Bahnhof-Joker.

**Wichtig:** Das sind Vorlagen. Der aktive Zug und seine Passagiere werden
weiterhin als Objekte im Speicher verwaltet und als JSON gespeichert.

## Einfaches Beispiel

In `Module/Zug/Daten/Wagentypen.psd1` steht:

```powershell
Second = @{
    Name                  = '2. Klasse'
    CapacityPerDeck       = 40
    HitPointsPerPassenger = 2.0
    AttackPerPassenger    = 0.35
    Price                 = 45
}
```

`New-Wagon` verwendet `CapacityPerDeck`, `Get-Stats` verwendet die HP- und
Angriffswerte, das Depot verwendet `Price`. **Ein Ort fuer die Definition.**

## Testen unter Windows PowerShell 5.1

Im ausgepackten Verzeichnis `SBB-JRPG`:

```powershell
.\SBB-JRPG-Tests.ps1 -SelfTest
.\SBB-JRPG-Tests.ps1 -Demo
.\SBB-JRPG-Main.ps1 -Offline -NewGame
```

Der Selbsttest kontrolliert neben der bisherigen Mechanik die sieben
Manifeste und die sechs Datentabellen. Keine Netzverbindung notwendig.

**Route prüfen:** Im Hauptmenü steht nach dem Neuladen unter
`LETZTE MELDUNGEN` jetzt `LIVE-API (Fahrplan)`, `OFFLINE (manuell)`
oder `OFFLINE (API-Fallback)`. Unter `Zugstatus und Strecke` steht
die Quelle ebenfalls. Der Offline-Modus führt keinen API-Aufruf aus.

**Hinweis zur Signatur:** Diese neuen/geaenderten Dateien sind **unsigniert**.
Mit deiner bekannten Entwicklungs-Signierung erst eine fertige Release-Kopie signieren.
