# Spielpakete und Vertrauen

## Für Spielerinnen und Spieler

Öffne die [offiziellen Vorabversionen](https://github.com/Susuli3/Susuli3-SBB-RPG-M122-LB3-TBZ-Schoolproject/releases).
Lade nur **ein** Spielarchiv aus dem Beschreibungstext herunter. Die letzten zwei Links mit «Source code»
erzeugt GitHub automatisch für die Entwicklung. Diese Anleitung gilt für die erneuerten Spielpakete zu v0.25 und neuere Ausgaben.

1. Entpacke das Spiel vollständig in einen leeren Ordner. Bei einem Update kannst du `saves` übernehmen.
2. Unter Windows öffnest du **Spiel starten.exe**. Auf macOS oder Linux führst du im Spielordner
   `pwsh -NoProfile -File ./Start.ps1` aus. PowerShell 7.6 oder neuer ist auf allen Systemen erforderlich.
3. Die Prüfung liest das signierte Dateiverzeichnis und prüft alle darin verzeichneten Dateien.
   Bei einem Fehler bleibt das Spiel geschlossen. Entpacke die offizielle Ausgabe erneut.
   Es gibt keine separate CER-Datei und kein Eingabefeld für einen Fingerabdruck.

### Erste Einrichtung unter Windows

Ein selbstsigniertes Programm kann vor dem Öffnen eine Windows-Warnung auslösen.
Prüfe vor dem Start den Herausgeber und die Herkunft des Downloads. Brich bei Zweifeln ab.
Schalte keine Schutzfunktion aus. Auf verwalteten Geräten hilft die zuständige IT.

Sind Stammzertifikat und Herausgeber schon bekannt, entfällt der Einrichtungsdialog.
Andernfalls fragt der Starter, ob er die öffentliche GitHub-API für diesen Tag aufrufen darf.
Er vergleicht den SHA-256-Wert des Starters und den Fingerabdruck des Zertifikats mit den
veröffentlichten Werten. Bei einem Netzwerkfehler oder Widerspruch bricht er ab.

Erst ein zweites ausdrückliches Ja erlaubt den Eintrag des öffentlichen Zertifikats
in die Speicher **Vertrauenswürdige Stammzertifizierungsstellen** und **Vertrauenswürdige
Herausgeber** des aktuellen Windows-Kontos. Diese Entscheidung gilt für alle mit diesem
Zertifikat signierten Programme. Windows kann zusätzlich nachfragen. Ein Nein im
Starter beendet ihn ohne Eintrag. Die Ausführungsrichtlinie bleibt unverändert.
Die einmalige Freigabe gilt bis zum Wechsel, Ablauf oder Entfernen des Zertifikats.

Zum Widerruf öffne `certmgr.msc`. Entferne in beiden genannten Speichern unter
«Zertifikate» ausschliesslich den bestätigten Eintrag **SBB-JRPG-Release**.
Der persönliche Schlüssel des Entwicklers gehört nicht zu diesen beiden Speichern.

### Was die Prüfung abdeckt

Das signierte CMS-Verzeichnis `Module/System/Paket.p7m` enthält das öffentliche Zertifikat
und SHA-256-Werte für die Programmdateien, Bibliotheken, Grafiken und Daten.
Die Starter vergleichen die Signatur mit dem beim Bau eingesetzten Fingerabdruck.
Der Paketstart lehnt fehlende und geänderte Dateien sowie zusätzliche Programmdateien ab.
Spielstände und eigene Fahrpläne sind nicht Teil der signierten Liste.
Für einen reinen Prüflauf dient `pwsh -NoProfile -File ./Start.ps1 -Pruefen`.
Die Erfolgsmeldung erscheint erst nach der gesamten Prüfung.

Die Prüfung im Paket ersetzt keine unabhängige Herkunftskontrolle des Starters.
Ein vollständiger Austausch des Downloads inklusive Starter ist durch eine Prüfung
im selben Download allein nicht auszuschliessen. Wer unabhängig prüfen möchte, vergleicht
den Fingerabdruck mit dem vom Projektteam separat mitgeteilten Wert. Unter «Technische
Prüfdaten» in den Release-Hinweisen stehen auch die beiden Archivprüfsummen.
Der direkte Aufruf von `SBB-JRPG-Main.ps1` in der Entwicklung enthält keine Paketprüfung.

## Einmalige Einrichtung durch den Maintainer

Voraussetzungen sind Windows, PowerShell 7.6+, Git, die [GitHub CLI](https://cli.github.com/)
und Adminrechte im Repository. Die folgenden Schritte gehören in den lokalen Git-Checkout.
Den Schlüssel niemals in ein ZIP, in Git oder in einen Chat kopieren.

1. In [Settings → Environments](https://github.com/Susuli3/Susuli3-SBB-RPG-M122-LB3-TBZ-Schoolproject/settings/environments)
   eine Umgebung mit dem Namen `release` erstellen.
2. **Required reviewers** einschalten und einen vertrauenswürdigen Reviewer wählen.
   Als alleiniger Maintainer `Susuli3` wählen und **Prevent self-review** ausgeschaltet lassen.
   Wenn möglich, das Umgehen der Regeln durch Administratoren deaktivieren.
3. Unter **Deployment branches and tags** die Option **Selected branches and tags**
   wählen. Genau eine Regel vom Typ **Tag** mit dem Muster `v*` einrichten und speichern.
   Die Auswahl «Branch» wäre hier falsch. Schreibzugriffe auf `main` und Versionstags
   möglichst mit Rulesets begrenzen. Vor der Freigabe den Commit, die Workflows und
   das Signierskript kontrollieren.
4. Im Projektordner die folgenden Befehle ausführen. Falls `gh` schon angemeldet ist,
   genügt `gh auth status` anstelle der Anmeldung.

```powershell
gh auth login --hostname github.com --web
pwsh -NoProfile -File ./Module/System/Werkzeuge/Set-ReleaseSigning.ps1
```

Das Skript ist auf `Susuli3/Susuli3-SBB-RPG-M122-LB3-TBZ-Schoolproject` festgelegt.
Mit `RELEASE` bestätigen. Beim ersten Mal entsteht ein dediziertes selbstsigniertes
RSA-Zertifikat für zwei Jahre im persönlichen Windows-Zertifikatsspeicher.
Den ausgegebenen SHA-256-Fingerabdruck separat aufbewahren und dem Empfänger mitteilen.
Den privaten Schlüssel über die Zertifikatsverwaltung passwortgeschützt offline sichern.
Nicht für andere Projekte einsetzen.

Das Hilfsskript erzeugt das PFX und ein Zufallspasswort im Speicher. Es übergibt beide
per Standardeingabe an die GitHub CLI. Das PFX enthält den privaten Schlüssel.
Damit erhält GitHub eine verschlüsselt verwahrte Kopie für die Release-Automation.
Unter der Umgebung `release` erscheinen zwei Secrets (`SIGNING_CERTIFICATE`,
`SIGNING_PASSWORD`) und eine öffentliche Variable (`SIGNING_SHA256`).
Der öffentliche SHA-256-Wert ist vom Windows-Thumbprint zu unterscheiden.

### Bestehendes Zertifikat wiederverwenden oder Einrichtung wiederholen

Ein vorhandenes, exportierbares, gültiges und ausschliesslich für dieses Projekt
verwendetes selbstsigniertes Code-Signing-Zertifikat kann weiterverwendet werden.
Dies erhält bereits eingerichtetes Vertrauen. Die erste Zeile listet Kandidaten auf.

```powershell
Get-ChildItem Cert:\CurrentUser\My -CodeSigningCert | Format-Table Subject, Thumbprint, NotAfter
$thumbprint = Read-Host 'Windows-Thumbprint des gewählten Zertifikats'
pwsh -NoProfile -File ./Module/System/Werkzeuge/Set-ReleaseSigning.ps1 -Thumbprint $thumbprint
```

Auch nach einem abgebrochenen Upload denselben Thumbprint nutzen. Die Einrichtung
ersetzt beide Secrets und den Fingerabdruck zusammen im selben Durchlauf. Bei einem
Fehler keine Freigabe erteilen, bis die Einrichtung erfolgreich wiederholt wurde.
Bei Verlust oder Kompromittierung die Secrets entfernen, Vertrauen widerrufen und
ein frisches Zertifikat mit neuem Fingerabdruck bereitstellen.

## Eine Vorabversion veröffentlichen

Ein reines Paketupdate erhält einen eigenen Git-Tag mit dem Zusatz `-pakete`.
Der Tag `v0.25-pakete` kennzeichnet den neuen Build und lässt den ursprünglichen
Tag `v0.25` und dessen Dateien unangetastet. Beide stehen für dieselbe Spielversion.
Die Downloadnamen bleiben `SBB-JRPG-v0.25.zip` und `SBB-JRPG-v0.25.tar.gz`.
Der Windows-Starter nutzt für die Prüfung den vollständigen Git-Tag.

Zuerst alle gewünschten Änderungen auf `main` committen und pushen. Nach grünem
Testlauf einmalig den passenden freien Tag auf dem geprüften Commit anlegen.

```powershell
git switch main
git pull --ff-only
git tag -a v0.25-pakete -m "SBB JRPG v0.25 – Spielpakete"
git push origin refs/tags/v0.25-pakete
```

Unter **Actions → Release** den Commit prüfen, **Review deployments** öffnen,
`release` auswählen und freigeben. Nur nach erfolgreicher Signaturprüfung erscheint
die Vorabversion unter **Releases**. Für neue Versionen einen neuen Tag verwenden.
Die historische Reihe `archiv/*` bleibt unabhängig. Tags niemals für Korrekturen
verschieben. Bei einem vorübergehenden Fehler den vollständigen fehlgeschlagenen
Lauf für denselben unveränderten Tag wiederholen.

| Prozess | Verhalten |
| --- | --- |
| Push auf `main` oder Pull Request | Windows baut das Alpenfenster mit .NET 10 und testet das entpackte Paket ohne Signiergeheimnisse. |
| Versions-Tag wie `v0.25-pakete` oder `v0.26` | Der Build prüft die Herkunft auf `main` und baut den Tag neu. |
| Freigabe der Umgebung | Eine eigene GitHub-Windows-VM signiert die Skripte, den Windows-Starter und das Verzeichnis. Sie prüft beide Archive nach dem Entpacken und entfernt das für den Build eingerichtete temporäre Vertrauen. |
| Publikation | Ein separater Job mit Schreibrecht kontrolliert Tag und Prüfsummen und veröffentlicht nur ZIP und TAR.GZ. Die Prüfsummen in den Hinweisen dienen auch dem Windows-Starter. Die Zeilen SBB-Zertifikat-SHA256 und SBB-Start-SHA256 deshalb unverändert lassen. Er erhält keine Signiergeheimnisse. |

Optional kann die Umgebungsvariable `SIGNING_TIMESTAMP_URL` auf einen kompatiblen
Authenticode-Zeitstempeldienst mit HTTP-URL zeigen. Dann ist ein Zeitstempel für
jede Signatur Pflicht. Ohne diesen Dienst können alte Signaturen nach Ablauf des
Zertifikats ungültig werden. Rechtzeitig vor Ablauf einen Zertifikatswechsel planen.

## Lokal ohne Signierung testen

Mit Git, PowerShell 7.6 und .NET-10-SDK im Checkout ausführen.

```powershell
$ziel = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
pwsh -NoProfile -File ./Module/System/Werkzeuge/Build-Release.ps1 -Tag v0.25-pakete -OutputDirectory $ziel
```

Der Build verwendet ausschliesslich den letzten Git-Commit. Für den ersten Build
werden die NuGet-Abhängigkeiten benötigt. Lokale Änderungen vorher committen.
Die interne ZIP trägt den Zusatz `-unsigned` und ist eine Vorstufe ohne Windows-Starter und ohne gültiges Dateiverzeichnis. Für den normalen lokalen Start den Git-Checkout verwenden. Das Skript überschreibt keine Pakete.
Die Kampfsimulationen gehören nicht zu diesem Ablauf.
