# SBB JRPG – Code-Guide: echte PowerShell-Module mit Manifesten

## 1. Der Grundgedanke

Du kannst dir jede `.psm1` als kleines Werkzeug vorstellen. Ein Werkzeug liefert
Funktionen für **ein** Thema: z. B. `Get-Stats` für den Zug oder `Save-Game` für Saves.
Ein `.ps1` unterhalb eines Moduls ist lediglich ein **internes Kapitel**, das vom Modul
geladen wird. Das ist einfacher zu lesen als eine einzige 300-Zeilen-Datei.

- **`.ps1`:** Skriptdatei (zum Ausführen oder per Dot-Sourcing einbinden).
- **`.psm1`:** PowerShell-Modul mit eigenem Variablenbereich und definierten Exporten.
- **`.psd1`:** Modulmanifest; Version, Metadaten, Dateiliste und erlaubte Exporte.
- **Dot-Sourcing `.`:** Bindet die Funktionen aus einer Unterdatei in das Modul ein.
- **`Import-Module`:** Macht die exportierten Funktionen eines anderen Moduls verfügbar.
- **`Export-ModuleMember`:** Legt fest, welche Funktionen als öffentliche Schnittstelle gelten.

Beispiel aus `Module/Zug/Zug.psm1`:

```powershell
. (Join-Path $PSScriptRoot 'Werte.ps1')
Export-ModuleMember -Function 'Get-Stats'
```

Im Projekt exportiert das Zugmodul ausserdem seine weiteren Funktionen.

## 2. Wer ist wofür zuständig?

| Modul | Zuständigkeit | Wichtige Funktionen |
|---|---|---|
| `Zug/Zug.psm1` | Passagiere, Wagen, Stats, Entgleisung | `New-Wagon`, `Get-Stats`, `Eject-Passengers`, `Restore-Wagons` |
| `Anzeige/Anzeige.psm1` | Texte, Konsolenansichten, Meldungen | `Show-Train`, `Show-BattleLogs`, `Read-Choice` |
| `Speicher/Speicher.psm1` | Neues Spiel, JSON, Backup, Kompatibilität | `New-Game`, `Set-SaveFile`, `Save-Game`, `Load-Game` |
| `Strecke/Strecke.psm1` | Fahrplan, Offline-Strecke, Formationen | `Get-Route`, `Offline-Route`, `New-Enemy` |
| `Kampf/Regeln/Regeln.psm1` | Kampfrechnungen, Fähigkeiten, Ergebnis | `Deal-Damage`, `Inspector-Check`, `End-Battle` |
| `Kampf/Ablauf/Ablauf.psm1` | Rundenreihenfolge, Gegnerzug, CLI-Kampf | `Battle-Loop`, `Enemy-Turn`, `Turn-Start` |
| `Depot/Depot.psm1` | Shop, Evolutionsmenü, Reparatur | `Buy-Item`, `Repair-TrainAtDepot`, `Depot-Loop` |

## 3. Warum gibt es noch einen Router?

`SBB-JRPG-Core-Modules-Router.ps1` importiert **einmal alle sieben `.psd1`-Manifeste** für
`Main.ps1` bzw. `Tests.ps1`. Er ist bewusst nur ein kleines Skript; er hat keine
Game-Logik und braucht keine eigene `.psm1`-Hülle.

Die Module importieren ihre benötigten Abhängigkeiten **zusätzlich selbst**.
Damit kann man z. B. `Zug.psd1` ohne das komplette Spiel separat nutzen.
Es gibt keine beabsichtigten zirkulären Modul-Abhängigkeiten.

## 4. Warum gab es mit `$script:SaveFile` vorher ein Problem?

Vorher wurden alle `.ps1`-Dateien in einen gemeinsamen Funktionsbereich geladen.
`Main.ps1` setzte `$script:SaveFile`, und `Save-Game` griff darauf zu.

Mit einem Modul hat `$script:` eine **andere Bedeutung**: den Variablenbereich
**dieses Moduls**, nicht den der Main-Datei. Deshalb gibt es jetzt:

```powershell
Set-SaveFile 'C:\Projekte\SBB-JRPG\saves\mein-zug.json'
Save-Game $game
$geladen = Load-Game
```

`Set-SaveFile` setzt den Pfad innerhalb von `Speicher.psm1`. Der Launcher ruft
es zu Spielbeginn und bei jedem Save-Slot-Wechsel auf. Die Tests verwenden
ihren eigenen Test-Pfad, sodass sie nicht die Spielerdateien überschreiben.

Das API-Modul benutzt dieselbe Idee mit `Set-RouteEndpoints`.

## 5. So läuft ein Kampf durch die Module

1. `Main.ps1` beginnt einen Kampf über `Begin-Battle` aus **Regeln**.
2. `Battle-Loop` aus **Ablauf** zeigt die Ansicht und liest eine Wahl.
3. `Action-Attack`, `Inspector-Check` usw. aus **Regeln** berechnen Folgen.
4. `Get-Stats` und `Eject-Passengers` aus **Zug** verändern Passagierwerte.
5. `Save-Game` aus **Speicher** schreibt den Zustand nach Aktionen.
6. `Enemy-Turn` aus **Ablauf** lässt die KI handeln.
7. `End-Battle` aus **Regeln** berechnet Sieg oder Niederlage.
8. Bei Niederlage setzt es `ReturnToDepot = $true`; `Main.ps1` öffnet das Depot.
9. `Repair-TrainAtDepot` wird nur bei Wahl von Service `[8]` ausgeführt.

## 6. API und Offline-Strecken

Die `Strecke` enthält vier logisch getrennte Dateien:

- `Streckenmodelle.ps1`: Datenstruktur eines Streckenabschnitts.
- `OfflineStrecken.ps1`: Demonstrationsroute als Ersatzdaten.
- `FahrplanAPI.ps1`: Abfrage der echten Verbindung mit Offline-Fallback.
- `Zugformationen.ps1`: liest erkannte Formationstypen oder nimmt Vorlagen.

So kann man die Offline-Strecken erweitern, ohne HTTP-Code anfassen zu müssen.
Die aktuellen Offline-Daten sind simuliert; die Formation-API ist experimentell.

## 7. Funktion selbst testen

Beispiel: Spieleigenschaften isoliert überprüfen:

```powershell
. .\SBB-JRPG-Core-Modules-Router.ps1
$zug = New-Train 'Testzug' 'S' @((New-Wagon 'Second'))
(Get-Stats $zug).Attack
```

Autosave (nur in einem Testordner!):

```powershell
Set-SaveFile (Join-Path $PWD 'test.json')
$spiel = New-Game (Offline-Route)
Save-Game $spiel
Load-Game
```

## 8. Debugging bei Modulfehlern

Bei `CommandNotFoundException`: Prüfe zuerst, ob das Modul importiert wurde,
ob der relative Dateipfad stimmt und ob die Funktion in `Export-ModuleMember` steht.
Bei falschem Speicherpfad: Prüfe den Aufruf `Set-SaveFile`.
Bei fehlenden Route-Werten: Prüfe `Set-RouteEndpoints`.

Syntax-Check in Windows PowerShell, im Projektordner:

```powershell
Get-ChildItem -Recurse -File | Where-Object { $_.Extension -in '.ps1','.psm1' } |
    ForEach-Object {
        $tokens = $null; $errors = $null
        [System.Management.Automation.Language.Parser]::ParseFile(
            $_.FullName, [ref]$tokens, [ref]$errors) | Out-Null
        if ($errors.Count -gt 0) { $errors | ForEach-Object { Write-Host $_ -ForegroundColor Red } }
    }
```

**Wichtig:** Tests ersetzen kein komplettes Playtesting. Die PowerShell-Runtime
war beim Erstellen dieser Version nicht verfügbar; führe `-SelfTest` zuerst aus.


## 9. Modulmanifeste (`.psd1`)

Bei jedem Modul liegen ein Manifest und eine Implementierung nebeneinander:

```text
Module/Zug/
  Zug.psd1          Modulmanifest und oeffentliche Funktionsliste
  Zug.psm1          Modul-Scope, interne Skripte laden, Exporte
  Wagen.ps1         Wagentypen
  Werte.ps1         Werte berechnen
  Passagiere.ps1    Passagiere und Personen-Items
```

`RootModule = 'Zug.psm1'` im Manifest verbindet beide. Der Router und die
Abhaengigkeits-Importe verwenden `.psd1` statt `.psm1`. Dadurch sind
`Get-Module Zug | Select Name, Version, Path` und `Test-ModuleManifest` sinnvoll.

`ModuleVersion = '1.0.0'` ist die erste Manifest-Version der Module. Eine neue
Gameplay-Version bedeutet nicht automatisch eine Aenderung jedes einzelnen
Moduls. Wenn du neue Funktionen exportierst, musst du beide Stellen pflegen:

- `Export-ModuleMember` im `.psm1` (tatsaechlicher Export).
- `FunctionsToExport` im `.psd1` (oeffentliche Schnittstelle/Metadaten).

`FileList` dokumentiert die Unterdateien, laedt sie aber nicht. Die interne
Dot-Sourcing-Struktur bleibt gleich. Abhaengigkeiten werden weiterhin
innerhalb der `.psm1` ueber `Import-Module` geladen, um keine zwei separaten
Abhaengigkeitslisten pflegen zu muessen.

**Test:** `Test-ModuleManifest .\Module\Zug\Zug.psd1` prueft den Aufbau;
`-SelfTest` prueft darueber hinaus alle sieben geladenen Manifeste.

**Signierung:** Diese neue Version ist absichtlich unsigniert. Nach Updates
kannst du beim Release alle `.ps1`, `.psm1` und `.psd1` gemeinsam signieren.

## 10. Datentabellen (seit der offiziellen v1.3)

Die Dateien im Ordner `Daten/` sind **keine** Modulmanifeste, obwohl auch
sie die Endung `.psd1` tragen. Die Module laden sie ueber
`Import-PowerShellDataFile`. Details und Beispiele stehen in `START-HIER.md`.

Die Modulmanifeste tragen jetzt wieder die **PowerShell-Standardnamen**
(`Zug.psd1` neben `Zug.psm1`). Datendateien tragen ebenfalls die Endung
`.psd1`, liegen zur Unterscheidung jedoch in `Daten/`.
