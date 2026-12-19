# SBB JRPG v0.10 - Wirtschaft, Wagenfähigkeiten und Regionalbosszüge

Rundenbasiertes Zugsystem in **Windows PowerShell 5.1**. Die CUI ist vollständig
spielbar; eine optionale WPF-GUI und eine grafische Weltkarte bleiben spätere
Vorhaben. Keine Internetverbindung nötig: Fahrpläne werden bei Bedarf zuerst
über die API geladen, bei Problemen kommt der Offline-Fallback.

## Starten und testen

Im entpackten Ordner `SBB-JRPG` Windows PowerShell 5.1 öffnen:

```powershell
.\SBB-JRPG-Main.ps1
.\SBB-JRPG-Main.ps1 -Offline -NewGame
.\SBB-JRPG-Tests.ps1 -SelfTest
.\SBB-JRPG-Tests.ps1 -Demo
```

Beide Einstiegsskripte konfigurieren Windows-Konsolen mit `chcp.com 65001`.
Dateien sind UTF-8 mit BOM. Kein Code-Signing im Entwicklungs-ZIP;
bereits signierte Dateien müssen nach einer Änderung neu signiert werden.

**Wichtig:** Vor dem Wechsel einen eigenen Backup-Ordner mit den bisherigen
Spielständen erstellen. Neue Zustandsfelder werden beim Laden ergänzt;
der JSON-Schemawert bleibt aus Kompatibilitätsgründen `Version = 1`.

## Bedienung

1. **Hauptmenü:** Spiel starten, Einstellungen, beenden.
2. **Spielstandwahl:** Laden, neu anlegen oder löschen.
3. **Depot:** Zug, Builder, Shop, Service, Inventar und Fahrten.
4. **Fahrten:** Aktuellen Kampf fortsetzen, neue Route, Offline-Teststrecke,
   Fahrplan, Regionalstatus oder optionaler Bosszug.
5. **Kampf:** Zwischenhalt-Countdown, Angriffe, Bahnhof-Joker, Wagenfähigkeiten,
   Billetkontrolle; mit `[9]` wird der laufende Kampf gespeichert und verlassen.

Ein begonnener Kampf wird **nicht** über das Netz aktualisiert. Gegner,
Passagiere, Abfahrten, Zähler und Buffs bleiben im Spielstand erhalten.

## Neuer Wagenkampf (v0.10)

- **1. Klasse / VIP-Sponsoring:** Ab vier eigenen 1.-Klasse-Passagieren.
  20% (aufgerundet) wechseln in eine aktive 2. Klasse mit freien Sitzplätzen.
  Die nächsten zwei eigenen Angriffe erhalten +30% auf den 2.-Klasse-Anteil.
- **2. Klasse / Klassenchaos:** Ab sechs eigenen 2.-Klasse-Passagieren und
  einem aktiven gegnerischen 1.-Klasse-Wagen. 15% der eigenen 2.-Klasse-
  Passagiere (aufgerundet) verlieren dauerhaft die Ticketgültigkeit.
  Die folgenden zwei gegnerischen Angriffe verlieren 30% ihres 1.-Klasse-Anteils.
- Beide Fähigkeiten verbrauchen einen Zug, besitzen einen dreirundigen
  Cooldown und benötigen **keine** gekauften Passagier-Items.
- **Billetkontrolle:** Pro Zug und Fahrtabschnitt nur ein Einsatz. Zufällige
  Schwarzfahrer werden zu Rundenbeginn neu bestimmt. Durch Klassenchaos
  dauerhaft ungültige Tickets bleiben zusätzlich bestehen.
- Eine erfolgreiche Kontrolle kann Personen auswerfen: deren HP und
  Angriffsbeitrag gehen verloren, bis Personen neu aufgenommen werden.
  Pro ausgeworfener Person fällt eine feste CHF-Busse an; die gesamte Busse
  wird auf **20% des aktuell verfügbaren Geldes** begrenzt.
- **Normaler Schaden** senkt nur die Wagen-HP; nicht den Angriff, solange der
  Wagen nicht entgleist. Ein Wagen bei 0 HP ist bis zum Wiederanhängen inaktiv.
- **Bahnhöfe und Depot:** Bestehende Stationaktionen und kostenloser
  Depot-Service bleiben erhalten. Es gibt keine magische Heilung durch VIPs.

Alte Schüler-/VIP-Items sind nicht mehr kaufbar. In alten Spielständen
vorhandene Exemplare werden **einmalig** mit CHF 12/15 pro Item erstattet.
Die ursprünglichen Daten bleiben aus Kompatibilitätsgründen als historische
Definitionen im Projekt.

## Shop und regionale Entwicklung

- **Marktnachfrage:** Jede gekaufte Ware wird nachgefragter, Preis +6% pro
  Nachfragepunkt (multiplikativ). Nachfrage sinkt nach je zwei Kämpfen um eins.
- **Lieferbestand:** 2. Klasse 3, 1. Klasse 2, Restaurant 1 zu Beginn;
  alle zwei abgeschlossenen Kämpfe wird wenigstens der Anfangsbestand
  wiederhergestellt. Verkaufte Lagerwagen gehen zurück ins Lieferangebot.
- **Upgrade-Preise:** Der erste Kauf behält seinen alten Basispreis.
  Weitere Stufen steigen um 30% pro Stufe **zusätzlich** zum Nachfrageaufschlag.
- **Neue kleine Upgrades:** Traktion (+5% Angriff je Stufe) und Energiereserve
  (+1 Maximalenergie je Stufe). Evolutionen schalten höhere Stufengrenzen frei.
- **Evolutionen:** S -> IR kostet CHF 180, IR -> IC CHF 360; dafür steigt
  das Maximum montierter Wagen von 5 auf 7 und 9, plus Upgradestufen.
- **Wagenverkauf:** Nicht montierte Wagen im Builder zum halben Basispreis
  (inklusive halbem Grundpreis einer vorhandenen Doppelstock-Evolution).
- **Marktbeute:** Nach jedem Sieg 12% Chance auf Marktnachschub. Nach sieben
  Fehlversuchen ist der achte Sieg garantiert erfolgreich. Der Spieler kann
  Nachfrage gezielt um 3 oder beim gesamten Shop um 1 senken.
- **Lieferantenverträge:** Drei Quest-Arten für begrenzte Rabatt- oder
  Preisgarantie-Einkäufe. Aktive Verträge und Vorteile werden gespeichert.
- **Reputation:** Gewinne und Vertragserfolge verbessern den Ruf; Niederlagen
  und ausgeworfene Schwarzfahrer senken ihn.
- **Regionalbosszüge:** Erster Boss ab Spielerstufe 2 und drei Siegen.
  Nach dem regionalen Boss sowie genug Ruf/Stufen wird der nächste
  Regionalbereich freigeschaltet. Das ist **noch keine reale Weltkarte**;
  die Regionalwahl beeinflusst die Gegner-Skalierung.

## Dynamische Kampfabrechnung

Die Abrechnung zeigt ihren Leistungsfaktor und die Teilbeiträge:
Gegnerlevel, relative Gegnerstärke (Wagen-HP und Angriff), verbleibende
Gesundheit, tatsächlich nützliche Spezialaktionen und nicht verwendete
Bahnhof-Joker-Gelegenheiten. Der Basiswert beträgt CHF 35 / 25 XP;
die Resultate sind begrenzt, damit Farming nicht explodiert.
Niederlagen sind ebenfalls dynamisch: knapp gegen Stärkere zu verlieren
ist günstiger als klar gegen Schwächere zu verlieren.

## Weitere Dokumentation

- `CODE-GUIDE.md`: Module, Funktionen, Save-Migration, Testaufbau.
- `CHANGELOG.md`: konsolidierter Änderungsverlauf.
- `Versions/`: historische Detailnotizen pro Version.

**Noch nicht implementiert:** grafische WPF-Oberfläche, Weltkarte, automatische
Live-Disruptionen, automatisch zugeordnete reale Formationsnummern. Reale
Formation bleibt eine experimentelle, optionale Quelle.
