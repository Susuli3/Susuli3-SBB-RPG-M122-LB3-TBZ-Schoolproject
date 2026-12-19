# Teststatus v0.22 – Karriere und Balance

## Native Laufzeit

PowerShell 7.6.3 Core unter Linux. Alle Simulationen führen die echten PowerShell-Aktions-, Gegner- und Kampfphasen aus. In den Simulationen wird lediglich das Speichern in den beiden beteiligten Modulen unterdrückt. Normale Selbsttests testen die echte Speicherung separat.

## 1650 Einzelkämpfe – letzte Balanceiteration

| Gruppe | Fälle | Siege | Ø Runden |
| --- | ---: | ---: | ---: |
| Alle 116 geordneten Basisformationen (1–4 Wagen, mindestens ein Personenwagen), je drei Gegner | 348 | 261 | 7,73 |
| 64 geordnete Paare aus acht Aktionen, je sechs Startwagenreihenfolgen | 384 | 240 | 12,57 |
| Taktikmatrix: 4 Stufen, 3 Formationen, normal/Boss, 9 Strategien, 3 Seeds | 648 | 464 | 6,13 |
| Startzug ohne gekauften Bahnhof-Joker, 40 Seeds je drei Gegner | 120 | 109 | 8,38 |
| Stichprobe höherer Formationstypen, Störungen und Upgrades | 150 | 69 | 5,51 |
| Gesamt | 1650 | 1143 | 8,08 |

507 Niederlagen, keine Kämpfe überschritten die Testgrenze von 40 Runden. Siege dauerten durchschnittlich 7,20 Runden. Die reine S-Bahn-Gegnergruppe des Startzuges gewann 29/40; die IR- und IC-Gegnergruppen gewannen je 40/40 (die Gegnerformationen und Störungen sind verschieden, nicht allein die Zugbezeichnung entscheidet). Dies sind isolierte Einzelkämpfe, keine garantierten Siegchancen im Spiel.

| Tatsächlich ausgeführte Aktion | Anzahl |
| --- | ---: |
| Angriff | 8237 |
| Verteidigen | 837 |
| Essen | 1397 |
| Billetkontrolle | 350 |
| Klassenchaos | 1574 |
| VIP-Sponsoring | 195 |
| Bahnhof: Wiederanhängen | 459 |
| Bahnhof: Passagiere | 276 |

Alle acht Aktionen wurden ausgeführt. Nicht verfügbare Aktionen verbrauchen keine Runde; die Strategie weicht auf andere Aktionen aus. Die neun Strategien der Taktikmatrix erzielten 48–55 Siege pro 72 Fälle; keine einzelne getestete Strategie dominiert alle Gegnertypen. Ein erster Lauf zeigte Heilungs-Stillstände und ein späterer Lauf eine regionale Fortschrittsfalle. Die finale Fassung begrenzt Heilung und regionale Gegnerstärke und nutzt Langkampfdruck.

## Karriere ab CHF 0

Sechs feste Zufallsseeds (11–16), reale Werkstattkäufe, kein Verkauf der Startwagen und keine künstlichen Gutschriften; maximal 105 Kämpfe je Lauf. Offline-Kartenfahrten, kostenloser Depotservice, adaptive Kampfstrategie, nach einer Niederlage Ausweichen auf Mittelland. Alle sechs erreichten IC, alle 15 Ziele und drei Bosse. Der erste zusätzliche Wagen wurde nach 2–5 Kämpfen gekauft. RegioExpress nach 9–12, InterRegio nach 32–36, InterCity nach 71–95 Kämpfen. Der Aufwand bis IC ist somit deutlich höher; das kann erst nach menschlichem Playtesting endgültig beurteilt werden.

Referenzdaten: [Einzelkampf-CSV](Balance-Ergebnis.csv), [Karriere-CSV](Karriere-Ergebnis.csv), [Fälle](BalanceFaelle.json). Die 15 Kartenstationen erlauben 210 gerichtete Bahnhofspaare. Die native API-Abfrage Zürich HB → Bern lieferte IC und zwei Halte; Wiederholung lieferte CACHE. Dies ist ein einzelner erfolgreicher Live-Test, keine Garantie für sämtliche Fahrplanverbindungen.

## Reproduktion

    ./SBB-JRPG-Tests.ps1 -SelfTest
    ./SBB-JRPG-Tests.ps1 -Balance
    ./SBB-JRPG-Tests.ps1 -Career

Optional: -SimulationOutput mit CSV-Zielpfad angeben. Offline-Simulationen können je nach Rechner einige Minuten dauern. Die Beispiele umfassen auch absichtliche Stressfälle, die nicht als regulärer Kaufzustand erreichbar sein müssen. Die unbeschränkte Menge möglicher späterer Formationen, Zufallswürfe, Vertragsentscheidungen, Positionen und Aktionsfolgen wurde nicht vollständig enumeriert. Insbesondere menschliche Spielweise, Windows-Terminaldarstellung und alle Live-API-Paare bleiben offen.

## v0.22.2 – Fahrtskalierung

Die frühere Fahrtskalierung wurde aus v0.21 wiederhergestellt: 4 Minuten je Spielrunde, Abschnittsgrenzen 1–8, Fallback 3. Die künstliche Verdoppelung und Obergrenze 14 wurden entfernt. Keine Kampfsimulationen durchgeführt. Die bestehende Selbsttest-Suite ist nach dieser Änderung noch auszuführen.
