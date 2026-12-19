# SBB JRPG v1.3 Preview — Start hier

Diese **Testversion** basiert auf **v1.1R**. Die Spielregeln und der JSON-Spielstand
sollen unveraendert bleiben. Teste sie zuerst in einem **separaten Ordner**.

## Die drei Arten von Dateien

| Datei | Aufgabe | Beispiel |
|---|---|---|
| `*-Manifest.psd1` | Modulversion, Metadaten und erlaubte Funktionen | `Zug-Manifest.psd1` |
| `*.psm1` | Laedt die internen Skripte und Datentabellen | `Zug.psm1` |
| `Daten/*.psd1` | **Nur Werte**: Zug-, Wagen-, Item- oder Streckenvorlagen | `Wagentypen.psd1` |
| `*.ps1` | Regeln, Abläufe, Menüs und Tests | `Wagen.ps1` |

Eine `*.psd1`-Datei kann entweder **Manifest** oder **Datentabelle** sein.
Der Name und der Ordner machen den Unterschied sofort sichtbar.

> Hinweis: `Zug-Manifest.psd1` ist absichtlich selbsterklaerend, aber nicht die
> uebliche PowerShell-Benennung (`Zug.psd1`). Darum benutzt dieses Spiel
> **explizite Import-Pfade**, und der Selbsttest prueft die Module ueber ihren
> Ordner. Fuer eine spaetere PowerShell-Gallery-Veröffentlichung waere der
> Standardname `Zug.psd1` vorzuziehen.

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

**Hinweis zur Signatur:** Diese neuen/geaenderten Dateien sind **unsigniert**.
Mit deiner bekannten Entwicklungs-Signierung erst eine fertige Release-Kopie signieren.
