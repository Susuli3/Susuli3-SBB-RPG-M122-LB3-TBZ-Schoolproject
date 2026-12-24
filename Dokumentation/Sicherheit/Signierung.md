# Spielpakete und Vertrauen

## Für Spielerinnen und Spieler

Ab `v0.25-pakete-2` gibt es einen gemeinsamen Einstieg auf Windows, macOS und Linux.

1. Wähle auf der [offiziellen Release-Seite](https://github.com/Susuli3/Susuli3-SBB-RPG-M122-LB3-TBZ-Schoolproject/releases) das Spiel als ZIP oder TAR.GZ. Die beiden automatischen «Source code»-Links sind für die Entwicklung.
2. Entpacke das Spiel in einen neuen Ordner. Übernimm bei Bedarf nur `saves`. Dateien alter Starter werden als unerwarteter Programmcode erkannt.
3. Öffne das Terminal im Ordner mit `SBB-JRPG-Main.ps1`. Du benötigst PowerShell 7.6 oder neuer.

```powershell
pwsh -NoProfile -File ./SBB-JRPG-Main.ps1
```

Für eine Prüfung ohne Spielstart hänge `-Pruefen` an. Bei einem Fehler entpacke die offizielle Ausgabe erneut.
Ein separates Zertifikat und die Eingabe eines Fingerabdrucks sind für die Paketprüfung nicht erforderlich.

### Windows und Herausgeber

Das Spiel verändert weder den Zertifikatsspeicher noch die Ausführungsrichtlinie.
Windows kann selbstsignierte Skripte vor dem Start blockieren. Prüfe die Herkunft
und wende dich auf einem verwalteten Gerät an die IT. Deaktiviere keine Schutzfunktionen.
Eine bestehende Vertrauenseinstellung aus einer früheren Ausgabe bleibt erhalten.
Sie gilt auch für andere mit demselben Zertifikat signierte Programme.

Zum Widerruf öffne `certmgr.msc`. Prüfe unter «Vertrauenswürdige Stammzertifizierungsstellen»
und «Vertrauenswürdige Herausgeber» den Fingerabdruck. Entferne nur den bestätigten Eintrag
für SBB-JRPG-Release aus diesen beiden Speichern. Lasse den persönlichen Schlüssel des
Entwicklers unter «Eigene Zertifikate» unverändert.

### Was die Prüfung abdeckt

Die signierte Ausgabe von `SBB-JRPG-Main.ps1` enthält den öffentlichen Fingerabdruck.
Sie prüft offline die CMS-Signatur von `Module/System/Paket.p7m`, den Herausgeber
und die SHA-256-Werte der Programmdateien, Bibliotheken, Grafiken und Daten.
Diese Prüfung erfolgt vor der Startbrücke und vor dem Import von Spielmodulen.
Fehlende oder geänderte Dateien sowie zusätzliche Programmdateien stoppen den Start.
Spielstände und eigene Fahrpläne dürfen neben dem Paket liegen.

Die interne Prüfung setzt einen echten Einstieg voraus. Sie kann keinen vollständigen
Austausch des Downloads samt Einstieg ausschliessen. Kontrolliere die Herkunft vor
dem Start. Die Release-Hinweise enthalten freiwillig nachprüfbare Archivprüfsummen
und den Fingerabdruck für einen unabhängigen Vergleich mit dem Projektteam.
Im Git-Checkout und in der lokalen, unsignierten Vorstufe ist keine Paketprüfung
möglich. `-Pruefen` liefert dort bewusst einen Fehler.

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

Ein reines Paketupdate erhält einen eigenen Git-Tag. Für die dritte Zusammenstellung
von v0.25 lautet er `v0.25-pakete-3`. Die Git-Tags `v0.25` und `v0.25-pakete` bleiben
unverändert. Beide Downloads behalten die Spielversion im Dateinamen.

Zuerst alle gewünschten Änderungen auf `main` committen und pushen. Nach grünem
Testlauf einmalig den passenden freien Tag auf dem geprüften Commit anlegen.

```powershell
git switch main
git pull --ff-only
git tag -a v0.25-pakete-3 -m "SBB JRPG v0.25 – Ein Spielfenster"
git push origin refs/tags/v0.25-pakete-3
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
| Versions-Tag wie `v0.25-pakete-2` oder `v0.26` | Der Build prüft die Herkunft auf `main` und baut den Tag neu. |
| Freigabe der Umgebung | Eine eigene GitHub-Windows-VM signiert die Skripte und das Verzeichnis. Sie prüft beide Archive nach dem Entpacken und entfernt das für den Build eingerichtete temporäre Vertrauen. |
| Publikation | Ein separater Job mit Schreibrecht kontrolliert Tag und Prüfsummen und veröffentlicht nur ZIP und TAR.GZ. Die Hinweise enthalten beide Archivprüfsummen und den öffentlichen Fingerabdruck. Er erhält keine Signiergeheimnisse. |

Optional kann die Umgebungsvariable `SIGNING_TIMESTAMP_URL` auf einen kompatiblen
Authenticode-Zeitstempeldienst mit HTTP-URL zeigen. Dann ist ein Zeitstempel für
jede Signatur Pflicht. Ohne diesen Dienst können alte Signaturen nach Ablauf des
Zertifikats ungültig werden. Rechtzeitig vor Ablauf einen Zertifikatswechsel planen.

## Lokal ohne Signierung testen

Mit Git, PowerShell 7.6 und .NET-10-SDK im Checkout ausführen.

```powershell
$ziel = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
pwsh -NoProfile -File ./Module/System/Werkzeuge/Build-Release.ps1 -Tag v0.25-pakete-3 -OutputDirectory $ziel
```

Der Build verwendet ausschliesslich den letzten Git-Commit. Für den ersten Build
werden die NuGet-Abhängigkeiten benötigt. Lokale Änderungen vorher committen.
Die interne ZIP trägt den Zusatz `-unsigned` und ist eine Vorstufe ohne signiertes Dateiverzeichnis. Für den normalen lokalen Start den Git-Checkout verwenden. Das Skript überschreibt keine Pakete.
Die Kampfsimulationen gehören nicht zu diesem Ablauf.
