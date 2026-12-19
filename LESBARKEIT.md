# SBB JRPG – Lesbarkeitsänderungen der früheren v1.1R

## Was damals geändert wurde

Dieses Dokument hält den Lesbarkeits-Refactor der v1.1R fest.
Die heutige v1.4 baut auf der offiziellen v1.3 auf und hat weitere
UI-Änderungen erhalten.

Die damalige v1.1R hat dieselben PowerShell-Module und Manifeste wie v1.1.
Die Implementierungen wurden **nicht neu programmiert**. Stattdessen wurden
lange, zusammengedrängte Ausdrücke auf mehrere Zeilen verteilt,
lokale Variablen in klar benannte Variablen umbenannt, und die Kommentare
genaue auf die jeweilige Datei bezogen.

- Menüs: Jede Aktion hat einen eigenen, sichtbar abgegrenzten Block.
- Kampf: Die Trennung zwischen Auswahl, gültiger Aktion, Autosave und
  gegnerischem Zug ist direkt im Code ersichtlich.
- Depot: Kostenprüfung, Upgrade und Protokollierung sind leichter zu verfolgen.
- Strecken: Offline-Fallback und die Umwandlung von API-Antworten in
  drei Streckenabschnitte sind dokumentiert.
- Speicher: Die Reihenfolge der drei Save-Backups ist erklärt.
- Zugwerte: Die Abhängigkeit von Passagieren und aktiven Wagen wird erläutert.
- Tests: Die Grenzen der Offline-Tests sind klar genannt.

**Nicht geändert:** Spielregeln, Zufallswahrscheinlichkeiten, Zahlenwerte,
Anzeigen- und Meldungstexte, API-Adressen, Save-Schema, Funktionsnamen,
Modul-Schnittstellen, Signatur-/Manifeststruktur und Startparameter.

## Wo man zum Lernen anfängt

1. `SBB-JRPG-Core-Modules-Router.ps1`: Importiert die Module.
2. `Module/Zug/Zug.psm1`: Lädt den Zugcode und exportiert Funktionen.
3. `Module/Zug/Wagen.ps1` und `Werte.ps1`: Zugobjekte und Statusberechnung.
4. `Module/Speicher/NeuesSpiel.ps1`: Ausgangszustand eines Spiels.
5. `Module/Kampf/Regeln/SchadenUndAktionen.ps1`: Reine Kampfregeln.
6. `Module/Kampf/Ablauf/Kampfmenue.ps1`: Eingabe und Rundenablauf.
7. `SBB-JRPG-Main.ps1`: Start, Slot-Auswahl und Hauptmenü.

## Unterschied zwischen Logik und Darstellung

Die Anzeige-Funktionen schreiben Texte, führen aber keine Kampfregeln aus.
Die Regeln ändern den Zustand des Spielobjekts; die Ablauf-Datei bestimmt,
wann eine Aktion aufgerufen wird. Anschliessend speichert `Save-Game`.

## Prüfen

Windows PowerShell 5.1 im Projektordner öffnen:

```powershell
.\SBB-JRPG-Tests.ps1 -SelfTest
.\SBB-JRPG-Tests.ps1 -Demo
.\SBB-JRPG-Main.ps1 -Offline -NewGame
```

Die statische Analyse hat die Ausführungstokens von v1.1 mit dieser
Version verglichen: Abgesehen von lokalen Variablennamen, Kommentaren,
Leerraum und überflüssigen Anweisungs-Trennzeichen sind sie identisch.
Ein Laufzeittest unter **Windows PowerShell 5.1** war in der
Erstellungsumgebung nicht möglich. Bitte den SelfTest vor produktivem Einsatz
auf Windows ausführen.

Wichtig: Nicht vorhandene `.psd1`-Exporte, neue Gameplay-Funktionen oder
zusätzliche Mechaniken wurden **nicht** eingeführt. Diese Version konzentriert
sich ausschliesslich auf Lesbarkeit.
