# SBB JRPG v1.8.2 - Fruehspiel-Balance und Textkorrekturen

Basis: v1.8.1. Die sieben Modulgruppen, das bestehende Depot,
der Strecken-Snapshot, der Bahnhofzaehler und das Speicherformat bleiben erhalten.

## Kampf-Balance

- Einfache Gegnerangriffe verwenden weiterhin die echte/simulierte Formation
  und die vorhandenen Schadensformeln.
- Ihre Angriffskraft wird bei niedriger **Spielerstufe** reduziert:
  Stufe 1: 55 %, Stufe 2: 65 %, Stufe 3: 75 %, Stufe 4: 85 %,
  Stufe 5: 95 %, ab Stufe 6: 100 %.
- Damit entfaellt ein Grossteil der extremen Startschwierigkeit; spaetere
  Gegner bleiben entsprechend ihrer Wagenzusammensetzung stark.
- Spielerangriffe, Trefferzuteilung auf Wagen, Passagiermechanik und
  Spezialaktionen wurden nicht geaendert.
- Im Kampfstatus steht die wirksame Angriffskraft mit Prozentangabe.
- Die Anpassung wird nur auf **Gegnerangriffe** angewendet. Vorhandene
  Spielstaende sind unveraendert kompatibel.

## Sprache und Zeichensatz

- Selbsttest- und Demoausgaben, Stufenaufstieg, Bahnhof-Joker,
  einzelne Depot- und Speichermeldungen sind nun konsequenter Deutsch.
- Die Konsole verwendet nun eine gemeinsame UTF-8-Startdatei:
  `SBB-JRPG-KonsolenEncoding.ps1`. Sie setzt bei normaler Windows-Konsole
  `chcp.com 65001` und konfiguriert die PowerShell-Ein-/Ausgabecodierung.
- Alle PowerShell-Quelldateien bleiben als UTF-8 mit genau einem BOM gespeichert.
- Die Debug-/API-Bezeichner und technischen Funktionsnamen bleiben unveraendert.

## Pruefung

```powershell
.\SBB-JRPG-Tests.ps1 -SelfTest
.\SBB-JRPG-Tests.ps1 -Demo
.\SBB-JRPG-Main.ps1 -Offline -NewGame
```

Windows PowerShell 5.1-Laufzeittests muessen auf Windows durchgefuehrt werden.
