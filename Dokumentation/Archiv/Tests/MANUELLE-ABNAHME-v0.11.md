# v0.11 - Manuelle DAU-/CUI-Abnahme (Windows PowerShell 5.1)

## Ohne Anleitung testen

- [ ] Neue Person startet `SBB-JRPG-Main.ps1` und erstellt einen Spielstand.
- [ ] Einführung kann angezeigt oder übersprungen werden.
- [ ] Ein erster Kampf lässt sich im Depot mit `[1]` starten.
- [ ] Ein Kampf kann allein mit `[1]` und `[6]` absolviert werden.
- [ ] `[H]`, `[8]`, falsche Eingaben und das Spezial-Untermenü `[A]` kosten keinen Zug.
- [ ] Nach dem Kampf funktioniert das kostenlose Depot-Service.
- [ ] Shop zeigt erst Kategorien, dann Wagen oder Upgrades.
- [ ] Gekaufter Wagen erscheint **nur im Lager**, dann im Builder montieren.
- [ ] Lieferanten- und Marktuntermenüs sind weiterhin erreichbar.
- [ ] Spielstand wechseln, speichern, neu laden und laufenden Kampf fortsetzen.
- [ ] Vorhandener v0.10-Spielstand öffnet sich ohne neues Tutorial.
- [ ] Animationen in Einstellungen ausschalten; beim Testen ohne Konsole keine Animationsfehler.

## Automatisch

```powershell
.\SBB-JRPG-Tests.ps1 -SelfTest
.\SBB-JRPG-Tests.ps1 -Demo
```

Die beiden Befehle brauchen eine normale Windows-PowerShell-5.1-Umgebung.
Sie ersetzen nicht die erste Liste.
