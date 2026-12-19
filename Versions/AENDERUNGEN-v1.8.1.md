# SBB JRPG v1.8.1 – Reparatur: Modulsichtbarkeit und UTF-8

**Basis:** Vollstaendiger Projektstand v1.8.

## Fehlerbehebung

1. `Speicher/SaveSchema.ps1` ruft `Initialize-WagonHealth` aus dem Zug-Modul
   auf. Die Funktion war in `Zug.psd1` nicht exportiert und deshalb fuer die
   Save-Migration nicht erreichbar. Sie wird nun explizit exportiert.
2. `Depot/DepotHub.ps1` besass zwei aufeinanderfolgende UTF-8-BOM-Marker.
   Windows PowerShell 5.1 hat dadurch `#requires` nicht als Direktive erkannt.
   Die Datei hat wieder genau einen BOM.
3. Die Einstiegsskripte `SBB-JRPG-Main.ps1` und `SBB-JRPG-Tests.ps1`
   stellen mit `chcp.com 65001` den klassischen Windows-Konsolenhost auf UTF-8.

## Qualitaetssicherung

- Neue Selbsttests fuer doppelten BOM und den oeffentlichen
  `Initialize-WagonHealth`-Modulvertrag.
- Alle Quelldateien und Manifeste statisch geprueft.
- Windows-PowerShell-5.1-Laufzeittests muessen auf Windows ausgefuehrt werden.

**Unveraendert:** Zugwerte, Schaden, Wagen-HP, Depotfunktionen, Halteplan,
API, Formationen, Menues und das JSON-Saveformat.
