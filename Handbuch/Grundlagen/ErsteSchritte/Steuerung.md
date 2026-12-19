# Steuerung und Bildschirmaufbau

## Eingabe

Das Spiel ist eine farbige Terminal-Oberfläche (CUI). Die Pfeiltasten bewegen den Fokus; Enter oder Leertaste bestätigt die Auswahl. Esc führt zurück. Die hervorgehobene Fokuszeile zeigt die aktuelle Aktion, auch wenn die Ansicht länger als das Fenster ist.

## Wiederkehrende Aktionen

- Spielhandbuch: öffnet das passende Kapitel zum aktuellen Menü.
- Esc: eine Ebene zurück. Im Hauptmenü erscheint eine Sicherheitsabfrage zum Beenden; Nein ist vorausgewählt, und erneutes Esc bricht ab. Im Kampf-Grundmenü öffnet Esc die Pause; Rückzug ist eine separate Entscheidung mit Ja-Bestätigung.
- Handbuch schliessen: kehrt direkt zur Spielansicht zurück.
- Zugdetails, Speichern und verlassen: kosten im Kampf keine Runde.
- Bild auf / Bild ab: blättert im Handbuch.
- Namen neuer Spielstände werden als Text eingegeben. In nicht unterstützten Konsolen bleibt die nummerierte Texteingabe als Rückfalloption erhalten.

## Visuelle Hinweise

Die Züge bestehen aus Pixelmasken. Gold steht für 1. Klasse, Silber für 2. Klasse, Mintgrün für Restaurant. Rot und XX markieren ausgefallene Wagen. HP-Leisten zeigen Gesundheit als Farbe und Zahl. Cyan kennzeichnet häufig Aktionen, Gelb Warnungen. Farben ergänzen die Beschriftungen; sie ersetzen sie nicht.

Grosse Zeichnungen haben Vorrang. Lange Züge werden umgebrochen. Bei besonders schmalen Fenstern werden kleinere Pixelmasken verwendet. Maximieren oder Vollbild gibt mehr Platz; die Schriftgrösse stellst du im Terminal ein. Die Bildschirmgrösse wird beim nächsten Zeichnen berücksichtigt.
