# Projektprüfung für SBB JRPG v0.25

Ausgangspunkt ist v0.24, Commit `5999f04a2ac91bf1dd8543a19a24af674d6cf16c`.
Die Prüfung umfasst die versionierten Projektdateien. Lokale Spielstände, erzeugte
Laufzeitbibliotheken, Git-Objekte und Dateien aus älteren Commits zählen nicht dazu.

## Was hat sich geändert?

| Bereich | Befund in v0.24 | Entscheidung für v0.25 |
|---|---|---|
| Mikroansicht | Die Bilder für erste Klasse, zweite Klasse und Restaurant waren pro Grafikmodus bytegleich. | Jede der beiden Varianten verwendet eine gemeinsame Datei `Mikro/Wagen.txt`. Die Farbrolle bleibt vom Wagen abhängig. |
| Lizenzen | Zwei Dateien enthielten denselben MIT-Text samt Rechtevermerken. | [Ein gemeinsamer Lizenztext](../Module/Anzeige/Fenster/Laufzeit/Lizenzen/SkiaSharp-HarfBuzzSharp.txt) mit [Zuordnung der Pakete](../Module/Anzeige/Fenster/Laufzeit/Lizenzen/README.md). |
| Animationen | JSON und XML enthielten dieselben acht Abläufe mit denselben Zeitwerten, Bewegungen und Effekten. | [Kampf.xml](../Assets/Animationen/Kampf.xml) ist die einzige Quelle. Das XSD prüft die Daten. JSON-Datei und zugehöriges Schema entfallen. |
| Texte | Acht Spielmodule lasen je sieben Sprachdateien. | [Gemeinsam](../Module/Gemeinsam/Gemeinsam.psm1) hält den Katalog für alle acht Module. Die Navigation des Handbuchs lädt bei Bedarf. |
| Depot | Drei Kaufzweige führten dieselbe Transaktion aus. Das Menü hielt eine weitere Liste der Preisschlüssel. | Eine gemeinsame Transaktion, ein [Shopkatalog](../Module/Depot/Daten/Shop.json) und getrennte Rückmeldungen für die drei Wagenarten. |
| Prüfungen | Zwei Testdateien prüften die PowerShell-Syntax. Sicherungen konnten im Projekt liegen bleiben. | Syntax und UTF-8-Signatur werden zusammen geprüft. Selbsttests ohne eigenen Speicherpfad nutzen einen temporären Ordner. |

Von 437 Dateien entfallen fünf überzählige Kopien und zwei Dateien der früheren
Animationsdaten. Hinzu kommen das gemeinsame Modul mit Manifest, das Prüfskript
und dieser Bericht. Damit verbleiben **434 Dateien mit 434 verschiedenen SHA-256-Werten**.
Die Prüfsummen beziehen sich auf die Arbeitskopie. Andere Zeilenenden können die Werte ändern.

## Struktur und Wartung

- Die 40 Versionsberichte und 25 früheren Testberichte liegen unverändert unter
  [Archiv/Versionen](Archiv/Versionen/) und [Archiv/Tests](Archiv/Tests/).
  Historische Pfade in diesen Berichten beziehen sich auf den jeweiligen damaligen Stand.
- Die zehn Modulmanifeste tragen die Version 0.25.0. Die expliziten Modulimporte
  enthalten keinen Kreis. Die neun bestehenden Module behalten ihre exportierten Befehle.
  Die Anzeige der Spielversion liest die Version des gemeinsamen Moduls.
- Die privaten Funktionen `Show-DepotOptions` und `Get-PassengerHPValue` hatten
  keine Aufrufer und wurden entfernt. Die Suche nach Verweisen deckt statische
  Namen ab. Sie beweist keine vollständige Laufzeitabdeckung.
- Klassische Sprites und Detailmasken bleiben getrennt, weil sie unterschiedliche
  Bildinformationen enthalten. Die beiden Oberflächen verwenden dieselben Spielregeln.
  Auch die Offline-Strecken, die API-Anbindung und der railML-Import erfüllen
  unterschiedliche Aufgaben. Das Streckenregister und die Einstellungsübersicht
  lassen sich aus den Quelldaten neu erzeugen.
- Die Tests für GitHub prüfen die Dateien vor dem Fensterbau. Der Signierablauf
  und die Voraussetzungen für eine Veröffentlichung bleiben unverändert.

## Nachprüfen

Im Stammverzeichnis eines Git-Checkouts mit PowerShell 7.6 ausführen.
Für die CSV einen freien Dateinamen ausserhalb des Projekts wählen.

```powershell
./Module/System/Werkzeuge/Pruefe-Projekt.ps1 -Inventar ../SBB-JRPG-v0.25-Inventar.csv
./SBB-JRPG-Tests.ps1 -SelfTest
```

Das Inventar enthält Pfad, Bereich, aus dem Pfad abgeleitete Aufgabe, erkannte
PowerShell-Funktionen, Grösse und SHA-256. Die Prüfung liest Dateien aus der
Arbeitskopie, die im Git-Index stehen. Neue Dateien zuerst mit Git erfassen.
Ohne `-Inventar` entsteht keine CSV. Das Spiel und die Selbsttests benötigen kein Git.

Für die Pflege der erzeugten Übersichten dient `./Module/System/Werkzeuge/Build-Daten.ps1`.
Nach dem Commit baut `./Module/System/Werkzeuge/Build-Release.ps1 -Tag v0.25` mit dem
.NET-10-SDK ein unsigniertes Paket aus HEAD und prüft eine entpackte Kopie.

## Vergleich mit v0.24

Im separaten Vergleich unter Linux stimmten die ausgegebenen Zeichen und
Steuersequenzen in 84 Kombinationen überein. Geprüft wurden sieben Fahrzeugmotive,
drei Grössen, zwei Pixelmodi und die beiden Ausgabewege Terminal und Avalonia.
Auch die Animationsdaten und 16 Shopfälle mit je CHF 0 und CHF 5000 stimmten überein.
Die Selbsttests prüfen für jede Wagenart zusätzlich einen fehlenden Franken,
den exakten Betrag und einen leeren Bestand.

Diese Vergleiche betreffen die erzeugten Daten vor der Bildschirmausgabe.
Ein interaktiver Test unter Windows und macOS, Live-Fahrplanabfragen, neue
Kampfsimulationen und die GitHub-Signierung waren nicht Teil dieser Prüfung.
Verschiedene Dateihashes schliessen fachliche Überschneidungen nicht aus.
