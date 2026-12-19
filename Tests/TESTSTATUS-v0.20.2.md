# Teststatus v0.20.2

## Behobene Regression

Die in v0.20.1 verwendete XML-Formatierung wandelte vier JavaScript-Pfeiloperatoren in HTML-Entities um. Der Browser dekodiert den Inhalt eines Skriptelements nicht wie XML. Damit schlug vor der Registrierung aller Ereignisse bereits das Parsen fehl. Der alte Test extrahierte dekodierten XML-Text und konnte diesen Fehler nicht erkennen. Die kommentierten CDATA-Grenzen schützen den Skripttext, ohne die HTML-Datei für den XML-Archivadapter inkompatibel zu machen.

## Ausgeführte Prüfungen

- Originaldatei aus v0.20.1: JavaScript-Syntaxfehler aus dem unveränderten HTML-Rohtext reproduziert.
- Korrigierte Datei: HTML- und XML-Parser akzeptieren die Struktur; 18 Kapitel, eindeutige IDs, 18 passende Navigationsziele, 107 gültige lokale Verweise, keine unzulässigen selbstschliessenden HTML-Elemente.
- JavaScript: Syntaxprüfung und Ausführung des tatsächlich im HTML-Skriptelement enthaltenen Rohtexts mit Node.js und simuliertem DOM auf Basis der tatsächlichen Kapiteltexte. Geprüft: vier Farbumschaltungen, ARIA-Zustand, Suche nach allen 18 Überschriften, Leerraum, Gross-/Kleinschreibung, kein Treffer, Ausschluss von Archivnotizen, alle 18 Kapitelverweise bei aktiver Suche.
- Änderungen gegenüber v0.20.1 beschränken sich auf Dokumentation, Versionsmetadaten und den Dokumentationstest; Spielregeln, Grafiken und Archivcode bleiben bytegleich.
- Neuer nativer Regressionstest prüft den rohen HTML-Skripttext unabhängig vom XML-Parser. Er ist Teil von SelfTest.

## Noch offene manuelle Abnahme

PowerShell 7.6 und ein funktionsfähiger Browser-Renderer stehen in der Buildumgebung nicht zur Verfügung. Die Simulation ersetzt keine echte Browser- oder Terminalabnahme. Insbesondere Drucklayout, sichtbare Farben und native Selbsttests wurden nicht live überprüft.

1. CODE-GUIDE.html lokal im Browser öffnen. Hell/Dunkel zweimal wechseln; Suche eingeben, leeren und einen ausgeblendeten Kapitelverweis öffnen.
2. Im Dunkelmodus Druckvorschau öffnen; Hintergrund und Text müssen kontrastreich sein.
3. `./SBB-JRPG-Tests.ps1 -SelfTest` ausführen.
4. `./SBB-JRPG-Tests.ps1 -Archive` und die Betriebsakten öffnen; Rückkehr und unveränderte Palette prüfen.
