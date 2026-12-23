# Teststatus v0.18.1

Die nativen Selbsttests wurden um Menüzuordnungen, Kartenbreiten, leere Kartenfortsetzungen und getrennte Kampfmeldungen ergänzt. Native Ausführung ist in der Build-Umgebung nicht möglich; die neuen Tests sind auf dem Zielsystem mit `-SelfTest` auszuführen.

Manuelle Abnahme: Kampf starten, Grundaktion [4] wählen, [H] öffnen und schliessen, [0] zurück; Runde und HP müssen gleich bleiben. [4] → [4] am Bahnhof, [2] → 0; Bahnhofmenü bleibt sichtbar. Rückzug [0] → N darf keinen Zug verbrauchen. Züge mit unterschiedlich vielen Wagen sollen den gleichen Sprite-Massstab zeigen. Karten bei schmalen/breiten Fenstern prüfen.
