# SBB JRPG v1.9 – Spielbarkeit und Codequalität

**Basis:** v1.8.3, keine WPF- oder Weltkarten-Änderungen.

## Bestätigte Probleme im Quellcode

- Die Regeln vergaben bei Siegen bereits CHF 35 und 25 XP, aber `Battle-Loop`
  öffnete direkt danach wieder ein Menü/Depot und löschte die kurze Meldung.
  Der Depotstatus zeigte Level, jedoch keine XP.
- Ein laufender Kampf liess sich über das Menü nur mit „Rückzug“ verlassen;
  das widersprach dem bereits vorhandenen Snapshot-Speichern.
- Eine ungültige Wagennummer konnte im Kampf ohne Feedback ignoriert werden.
- Bei einem beschädigten Hauptspielstand ohne ladbares Backup konnte der
  Launcher stattdessen unbeabsichtigt ein neues Spiel anlegen.

## Änderungen

1. Dauerhafte Ergebnissicht nach jedem Kampf, mit bestätigbarer Rückkehr.
2. Sieg/Niederlage im Ereignislog, mit Geld-, XP- und Stufeninformation.
3. XP-Stand und nächste Stufenschwelle im Depot.
4. `[9]` im Kampf pausiert, speichert und verlässt das Spiel, `[0]` bleibt Rückzug.
5. Ein beim Laden bereits beendeter Kampf wird ohne neuen Spielerzug verrechnet.
6. Schutz vor zweifacher Belohnung durch `End-Battle` ohne aktiven Kampf.
7. Kein stilles Überschreiben beschädigter Save-Dateien.
8. Auch Shop-Käufe, Fehlermeldungen und unzulässige Aktionen bleiben
   lesbar, bis der Spieler ENTER drückt.
9. Ressourcen und Abklingzeit werden vor der Rundenanzeige aktualisiert;
   Restaurant-Effekte erscheinen im Ereignislog.
10. Neue Offline-Tests für Auszahlung, Aufstieg, Savepersistenz, Doppelabrechnung
   und Halte-Countdown nach Laden.

## Bewusst unverändert

- Schadensformeln, Gegnerstufen-Skalierung, Ticketkontrolle und Bahnhof-Joker.
- Datentabellen, sieben Module, Dateinamen, Save-Schema `Version = 1`.
- Live-Fahrplan, Formation-API, Offline-Fallback, Wagen-Builder und Service.
- CLI-Gestaltung ohne Tabellenredesign und ohne Emojis.
- `-SelfTest`, `-Demo`, UTF-8-BOM und `chcp.com 65001`.

## Verifikation

Dateistruktur, Exportlisten, Encoding, Imports und ZIP-Integrität können
statisch geprüft werden. Der verpflichtende Lauf unter Windows PowerShell 5.1
muss auf dem Zielsystem erfolgen. Tests: `-SelfTest`, `-Demo` sowie manuell
Sieg, Niederlage, `[9]` und Wiederaufnahme.
