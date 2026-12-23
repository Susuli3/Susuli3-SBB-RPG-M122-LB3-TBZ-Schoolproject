# SBB JRPG v0.5.2 - Layout-Reparatur

Ausgangspunkt: v0.5.1 (Dynamic Alignment Fix).

## Behoben
- Alle Wagen werden aus einem gemeinsamen Satz Spaltenbreiten ausgerichtet.
- Im schmalen Fenster verwenden alle Wagen dieselbe mehrzeilige Darstellung.
- Depot-Taste, Artikel, Preis und Beschreibung verwenden gemeinsame Breiten fuer alle drei Kategorien.
- Lange Depot-Beschreibungen werden vollstaendig und ohne Tabellenkoepfe umgebrochen.
- Zugstatus und Kampfstatus zeigen wieder stabile, vertraute Zeilengruppen statt einer wechselnden Feldkette.
- Streckendetails erscheinen wieder in den vertrauten Feldpaaren, aber dynamisch.
- Lange Ereignismeldungen werden umgebrochen, ihr gespeicherter Inhalt bleibt unveraendert.
- Die Modul-Router-Imports werden mit -Force aktualisiert, um veraltete Module aus vorherigen Entwicklungs-Versionen im selben PowerShell-Prozess zu vermeiden.
- Selbsttests fuer breite und schmale Konsole, Wagen- und Depot-Ausrichtung.

## Unveraendert
- Kampfregeln, Depot-Kaufaktionen, Balancing, Tabellenwerte, Strecken/API-Verhalten.
- Save-Format, Modulorganisation, -SelfTest und -Demo.
- Keine Emojis im Spiel.

## Hinweis
PowerShell 5.1 ist auf dem Erstellungssystem nicht vorhanden. Die Tests wurden
statisch geprueft; bitte -SelfTest auf Windows PowerShell 5.1 ausfuehren.
