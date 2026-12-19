# v0.13.2 – Handbuchbibliothek

- `./SBB-JRPG-Tests.ps1 -SelfTest` und `./SBB-JRPG-Tests.ps1 -Demo` ausführen.
- Hauptmenü: H, drei Bücher prüfen, Unterkapitel öffnen, 0 jeweils eine Ebene zurück.
- Fahrtenmenü: H öffnet Buch II. Aktiver Kampf: H öffnet das Kampfkapitel. Unterkapitel auswählen; Q schliesst direkt. Runde, HP, Energie und Ressourcen unverändert prüfen.
- Spezialaktionen: H und Q; das Spezialaktionen-Menü muss erneut angezeigt werden.
- Depot: H öffnet Buch III. Shop, Wagen, Upgrades, Markt, Verträge und Zugbau: H öffnet passenden Kontext; Q kehrt zu diesem Menü zurück.
- Niederlage aus beiden Büchern öffnen: identischer Text; 0 kehrt jeweils zum richtigen Buch zurück.
- Beliebiges Unterkapitel: ungültige Eingaben ändern die Ansicht nicht. H führt zum Gesamtindex; 0/ENTER geht eine Ebene zurück.
- Änderungen an Spielstand, Kämpfen und Einkaufsvorgängen dürfen durch Handbuchnavigation nicht entstehen.

Native Ausführung in PowerShell 7.6 ist für dieses Paket noch ausstehend.
