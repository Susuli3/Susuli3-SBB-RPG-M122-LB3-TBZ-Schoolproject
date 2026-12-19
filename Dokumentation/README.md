# Technische Dokumentation

| Datei | Zweck | Beziehung |
|---|---|---|
| CODE-GUIDE.html | Offline lesbares technisches Handbuch und Archivansicht | Lädt lokal CSS und JS |
| CODE-GUIDE.css | Darstellung für hell/dunkel und Druck | Präsentation |
| CODE-GUIDE.js | Kapitelnavigation, Suche, Archivumschaltung | Ergänzt semantisches HTML |
| ../README.md | Projektstart und Bedienung | Spieler-/Entwicklereinstieg |
| ../CHANGELOG.md | Änderungen pro Version | Verweist auf historische Akten |
| ../Versions/ | Historische Detailakten | Nicht als aktuelle Anleitung verwenden |
| ../Tests/TESTSTATUS-* | Testnachweise und Einschränkungen | Versionsbezogen |
| ../Handbuch/ | Spielanleitungen als Markdown-Kapitel plus JSON-Navigation | Wird im Spiel als Bücher dargestellt |

Das HTML bleibt semantischer Quelltext; CSS und JavaScript sind separat formatiert. Skripte dokumentieren Zweck und Modulgrenzen in Kommentaren. Pixelmasken bleiben reine Bilddaten; ihre Bedeutung steht in Assets/README.md.
