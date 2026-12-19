# SBB JRPG v1.6.1 – PowerShell-Spiel (ICT M122)

Ein rundenbasiertes Zug-JRPG für **Windows PowerShell 5.1**. Du steuerst einen
Zug, kämpfst gegen andere Züge, kaufst Wagen und Verbesserungen im Depot und
kannst echte Fahrplandaten verwenden. Bei fehlender API-Verbindung stehen
Offline-Daten zur Verfügung.

**Dokumentation:**

- **`README.md`** (diese Datei): Starten, spielen, testen, Spielstände übernehmen.
- **`CODE-GUIDE.md`**: Aufbau der Module, Datentabellen, Regeln und Anzeige verstehen.
- **`CHANGELOG.md`**: Entwicklung und Änderungen der einzelnen Versionen.

## Schnellstart

ZIP in einen eigenen Ordner entpacken und Windows PowerShell 5.1 im Ordner
`SBB-JRPG` öffnen:

```powershell
# Neues Spiel; zuerst Live-Fahrplan-API, bei Fehlern Offline-Fallback
.\SBB-JRPG-Main.ps1 -NewGame

# Neues Spiel vollständig ohne API-Fahrplanaufruf
.\SBB-JRPG-Main.ps1 -Offline -NewGame

# Alle integrierten Selbsttests (ohne Bildschirmbereinigung)
.\SBB-JRPG-Tests.ps1 -SelfTest

# Nicht-interaktive Demonstration
.\SBB-JRPG-Tests.ps1 -Demo
```

Ohne `-NewGame` kannst du einen vorhandenen Spielstand auswählen oder einen
neuen anlegen. Mit `-SavePath` wird eine konkrete Speicherdatei angegeben:

```powershell
.\SBB-JRPG-Main.ps1 -Offline -NewGame -SavePath '.\saves\mein-zug.json'
```

Standardmässig sind Start und Ziel **Zürich HB** und **Bern**. Andere Orte:

```powershell
.\SBB-JRPG-Main.ps1 -NewGame -From 'Zürich HB' -To 'Bern'
```

## Spielprinzip

- **Wagen:** Zweite Klasse bietet mehr Kapazität/HP, erste Klasse mehr Schaden;
  das Restaurant produziert Essen. Züge und Wagen lassen sich weiterentwickeln.
- **Passagiere:** Normale HP-Verluste reduzieren den Angriff nicht unmittelbar.
  Entfernte Passagiere können dagegen HP **und** Angriff reduzieren.
- **Entgleisungen:** Entgleiste Wagen verlieren vorübergehend ihre Effekte.
  Die Wiederanbindung erfordert Bahnhof-Aktionen in getrennten Runden.
- **Billetkontrolle:** Eine Person/Fähigkeit mit Zufallseffekten und Abklingzeit.
- **Depot:** Wagen, Verbesserungen, Personen-Items und kostenloser Service.
  Nach einer Niederlage kommst du mit 0 HP zurück; erst Service `[8]` stellt
  den Zug wieder her.
- **Spielstände:** JSON, Save-Slots, Autosave und drei rotierende Backups je
  Spielstand. Neue Saves werden vor dem Ersetzen als temporaere Datei geprueft.
  Wenn die Hauptdatei beschaedigt ist, wird das juengste gueltige Backup geladen.
  Alte Saves werden ueber `Update-SaveSchema` ergaenzt; Schema-Version 1.

## Live-Daten und Offline-Modus

Bei einem neuen Spiel bzw. einer neu geladenen Route wird ohne `-Offline`
zuerst die Swiss Transport API versucht. Misslingt die Anfrage oder liefert
sie keine brauchbare Verbindung, nutzt das Spiel die Offline-Beispielroute.

Die tatsächlich verwendete Quelle ist unter anderem in `LETZTE MELDUNGEN`
und bei `Zugstatus und Strecke` erkennbar:

- `LIVE-API (Fahrplan)` – Fahrplan wurde aus der API übernommen.
- `OFFLINE (manuell)` – Start mit `-Offline`.
- `OFFLINE (API-Fallback)` – API-Versuch schlug fehl.
- `OFFLINE (simuliert)` – mögliche Kennzeichnung älterer Spielstände.

**Grenzen:** Die Auslastung wird in der bestehenden Implementierung aus
`journey.capacity2nd` abgeleitet; dieser Wert ist nicht zuverlässig als
Auslastungsstufe nachgewiesen. Echte Gegnerformationen bleiben experimentell.
Das sind bestehende Einschränkungen, keine Neuerungen dieser Dokumentation.

## Darstellung und Stabilitaet in v1.6

`Module/Anzeige/Raster.ps1` berechnet Abstände und Textumbrüche dynamisch,
**ohne** das vertraute Interface in Tabellen mit Spaltenüberschriften zu
verwandeln:

- Wagen eines Zuges richten sich nach gemeinsam ermittelten Feldbreiten.
- Alle drei Depot-Bereiche teilen ihre Abstände für Taste, Artikel und Preis.
- Vollständige Erklärungen sollen auch in schmalen Fenstern erhalten bleiben.
- Zugwerte, Kampfstatus, Streckendetails und Meldungen erhalten bei Bedarf
  mehrere Zeilen.

Die Spieltexte und der Code enthalten keine Emojis.

## Grundlegender Projektaufbau

```text
SBB-JRPG/
├── SBB-JRPG-Main.ps1                   Spiel-Launcher und Hauptmenü
├── SBB-JRPG-Tests.ps1                  -SelfTest und -Demo
├── Tests/                              Zusätzliche automatische Regressionstests
├── SBB-JRPG-Core-Modules-Router.ps1    Importiert sieben Module
├── Module/
│   ├── Zug/                            Wagen, Passagiere und Zugwerte
│   │   └── Daten/                      Wagen, Zugtypen, Personengruppen
│   ├── Anzeige/                        Konsole, Raster und Meldungen
│   ├── Speicher/                       Neues Spiel, JSON und Backups
│   ├── Strecke/                        API, Offline-Strecken, Formationen
│   │   └── Daten/                      Offline-Strecken, Gegnerformationen
│   ├── Kampf/
│   │   ├── Regeln/                     Schaden, Fähigkeiten und Ergebnis
│   │   └── Ablauf/                     Kampfmenü und Runden
│   └── Depot/                          Shop und Service
│       └── Daten/                      Upgrade-Preise
├── README.md
├── CODE-GUIDE.md
├── CHANGELOG.md
└── Versions/                           Versionseigene Änderungsnotizen
```

Jedes der sieben Module besitzt eine gleichnamige `.psm1` und `.psd1` im
Modulordner. Die **Daten-`.psd1`** liegen dagegen in `Daten/`. Das ist die
konventionelle Unterscheidung zwischen Modulmanifest und Spieldatentabelle.

## Fehlerbehebung in v1.6.1

- Behebt den Absturz von `Save-Game` beim zweiten und allen weiteren
  Speichervorgaengen unter Windows PowerShell 5.1.
- Neues Spiel, Depot, Autosaves und Streckenfortschritt koennen wieder
  denselben Save-Slot aktualisieren.
- Der Selbsttest prueft jetzt fuenf aufeinanderfolgende Speicherungen,
  Etappenfortschritt, alle drei Backups und temporaere Dateien.
- Bestehende JSON-Saves bleiben kompatibel. Details: `CHANGELOG.md`.

## Was v1.6 eingefuehrt hat

- Der Kampfablauf verwendet ausdrueckliche Aktionsergebnisse mit `Success`,
  `ConsumesTurn` und `Message`. Bisherige Textfunktionen bleiben verfuegbar.
- Das Speichermodul prueft neue JSON-Dateien **vor** dem atomaren Ersetzen
  und kann `backup1`, `backup2` oder `backup3` einlesen.
- Depot-Texte, Wagen-Effekttexte und Upgrade-Grenzen stammen nun aus ihren
  vorhandenen `.psd1`-Datentabellen statt aus mehrfachen Textkonstanten.
- Die Modulmanifeste sind die einzige Liste oeffentlicher Funktionen.
- `Tests/Regression.ps1` erweitert `-SelfTest` um Syntax-, Speicher-,
  Modul- und Aktionsergebnis-Tests. Es braucht weder Pester noch Internet.

Diese Version aendert keine beabsichtigten Kampfwerte, Kosten oder Ausgaben.
Die API wird nicht erweitert; WPF ist weiterhin ein separates Vorhaben.

## Bestehende Spielstände übernehmen

1. Den bisher funktionierenden Projektordner **behalten**.
2. Die neue ZIP in einen **separaten** Ordner entpacken.
3. Vorhandene `saves/` und zugehörige `backups/` bei Bedarf in die entsprechenden
   relativen Verzeichnisse der neuen Kopie übernehmen.
4. Zuerst `-SelfTest` ausführen und ein neues Test-Save verwenden.
5. Erst danach vorhandene Spielstände ausprobieren. Bei Problemen zur alten
   Projektkopie zurückkehren.

## Hinweise zum Testen und Signieren

Die bereitgestellte Version wurde bei der Erstellung **nicht unter Windows
PowerShell 5.1 ausgeführt**. Ein bestandener Strukturcheck ersetzt den
Selbsttest und das tatsächliche Durchspielen auf deinem Windows-PC nicht.

Die Skripte sind **nicht Authenticode-signiert**. Für einen Release können
`.ps1`, `.psm1` und `.psd1` nach dem letzten Bearbeiten signiert werden.
Entwicklungsdateien sollten unsigniert bleiben, wenn sie laufend geändert werden.
