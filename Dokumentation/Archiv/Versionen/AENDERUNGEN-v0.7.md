# Änderungen v0.7 – Depot und Zug-Builder

Diese Datei ist die historische, versionsspezifische Ergänzung.
Der aktuelle Einstieg ist `README.md`, die Technik steht in `CODE-GUIDE.md`.

- Das bisherige Hauptmenü wurde zu Titelbildschirm + Spielstandauswahl +
  **Depot als zentralem Hub** umorganisiert. Save-Laden, Neuanlage und
  bestätigtes Löschen sind vor dem Depot erreichbar.
- Separate Unteransichten für Builder, Shop, Service, Zugstatus,
  Inventar/Personal und Fahrten. Alle Unterseiten kehren ins Depot zurück.
- Zugbestand (`OwnedWagons`) ist unabhängig von aktiven Wagen (`Wagons`).
  Ein Kauf geht in den Bestand; Montage/Abstellen/Reihenfolge im Builder.
- `Wagon.HP` ist die neue individuelle Lebensenergie. Frontwagen schützen
  nachfolgende Wagen. Bei HP 0 entgleist der Wagen. Das Restaurant erhält
  20 eigene HP ohne Passagiere.
- Depot-Service hat Komplettservice, Wagen-Reparatur, Passagiere und Energie.
  Keine neuen Reparaturkosten; Bahnhof-Reparatur bleibt zweistufig und
  nicht in aufeinanderfolgenden Runden erlaubt.
- `Update-SaveSchema` migriert v0.6.x-Saves (neuer Bestand und neue HP).
  JSON-Version, Dateinamen und bestehende Backups bleiben kompatibel.
- `Tests/BuilderUndGesundheit.ps1` erweitert die bisherigen Selbsttests.

**Bewusst nicht enthalten:** Weltkarte, WPF, neue API-Funktionen,
komplexere Passagierklassen oder geänderte Shoppreise.

**Achtung:** Das ist eine echte Erweiterung der Kampfmechanik. Die normale
Schadensverteilung und maximalen HP ändern sich. Die Tests müssen auf Windows
PowerShell 5.1 ausgeführt werden, bevor bestehende Saves übernommen werden.
