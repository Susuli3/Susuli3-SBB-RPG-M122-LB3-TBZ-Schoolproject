# SBB JRPG – Releases und Signaturen

## Spiel herunterladen und prüfen

Unter [Releases](https://github.com/Susuli3/Susuli3-SBB-RPG-M122-LB3-TBZ-Schoolproject/releases)
das angehängte **SBB-JRPG-v0.24.zip** oder die gewünschte neuere Version wählen.
Die automatisch erzeugten «Source code»-Archive enthalten den unsignierten Quellcode.
Die zugehörige Datei `.zip.sha256` und `SBB-JRPG-Release.cer` ebenfalls herunterladen.

In PowerShell 7.6 im Downloadordner die Versionsnummer anpassen und prüfen.

```powershell
$zip = 'SBB-JRPG-v0.24.zip'
$erwartet = (Get-Content -LiteralPath "$zip.sha256" -Raw).Split(' ')[0]
if ((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne $erwartet) {
    throw 'ZIP stimmt nicht mit der Prüfsumme überein.'
}
(Get-FileHash -LiteralPath .\SBB-JRPG-Release.cer -Algorithm SHA256).Hash
```

Der letzte Wert ist der **SHA-256-Fingerabdruck des öffentlichen Zertifikats**.
Vom Autor auf einem zweiten Weg bestätigen lassen, etwa persönlich in der Schule.
Die Prüfsumme auf derselben Downloadseite allein beweist die Herkunft nicht.
Bei Abweichung weder installieren noch starten.

### Windows und einmaliges Vertrauen

Das Projekt verwendet ein selbstsigniertes Zertifikat. Wer dem Herausgeber dauerhaft
vertraut, kann nach dem unabhängigen Vergleich die öffentliche CER über `certmgr.msc`
nur für den **aktuellen Benutzer** importieren. Im jeweiligen Ordner unter
«Zertifikate» per Rechtsklick «Alle Aufgaben» → «Importieren» wählen.

1. «Vertrauenswürdige Stammzertifizierungsstellen» für das geprüfte selbstsignierte Zertifikat.
2. «Vertrauenswürdige Herausgeber» für die dauerhafte Freigabe in PowerShell.

Diese Entscheidung betrifft auch andere Skripte mit demselben Signaturschlüssel.
Nur auf eigenen Geräten und gemäss den geltenden Regeln durchführen. Auf verwalteten
Schulgeräten ist die IT zuständig. Bei einem Zertifikatswechsel erneut vergleichen.
Zum Widerrufen den entsprechenden Eintrag in beiden Ordnern entfernen.
Das Spiel verändert weder diese Speicher noch die Ausführungsrichtlinie.

ZIP in einen neuen Ordner entpacken. Im entpackten Spielordner vor dem ersten Start
den bestätigten 64-stelligen SHA-256-Wert eingeben und alle PowerShell-Dateien prüfen.

```powershell
$pin = (Read-Host 'Bestätigter SHA-256-Fingerabdruck').Trim()
if ($pin -notmatch '^[0-9a-f]{64}$') { throw 'Ungültiger Fingerabdruck.' }
$dateien = @(Get-ChildItem -File -Recurse -Force | Where-Object Extension -In '.ps1','.psm1','.psd1')
if (-not (Test-Path .\SBB-JRPG-Main.ps1 -PathType Leaf)) { throw 'Spielordner öffnen.' }
foreach ($datei in $dateien) {
    $sig = Get-AuthenticodeSignature -LiteralPath $datei.FullName
    if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.GetCertHashString('SHA256') -ne $pin) {
        throw "Nicht bestätigt: $($datei.FullName)"
    }
}
Write-Host "$($dateien.Count) PowerShell-Dateien geprüft."
```

Danach `pwsh -NoProfile -File ./SBB-JRPG-Main.ps1` starten. Für die Authenticode-Prüfung
ist Windows erforderlich. Unter macOS und Linux lässt sich die ZIP-Prüfsumme vergleichen.
Die Signaturen betreffen PowerShell-Dateien. Der ZIP-Hash deckt auch die kompilierten
Bibliotheken, Daten und Grafiken ab. Er ist selbst keine digitale Signatur.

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

Zuerst alle gewünschten Änderungen auf `main` committen und pushen. Nach grünem
Testlauf einmalig den passenden freien Tag auf dem geprüften Commit anlegen.

```powershell
git switch main
git pull --ff-only
git tag v0.24
git push origin refs/tags/v0.24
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
| Versions-Tag wie `v0.24` oder `v0.24.1` | Der Build prüft die Herkunft auf `main` und baut den Tag neu. |
| Freigabe der Umgebung | Eine eigene GitHub-Windows-VM signiert alle `.ps1`, `.psm1` und `.psd1` und prüft sie nach erneutem Entpacken. Nur dort wird der geprüfte öffentliche Schlüssel kurzzeitig im Stammzertifikatsspeicher hinterlegt und anschliessend entfernt. |
| Publikation | Ein separater Job mit Schreibrecht kontrolliert Tag und Prüfsummen und veröffentlicht ZIP, CER und beide SHA-256-Dateien. Er erhält keine Signiergeheimnisse. |

Optional kann die Umgebungsvariable `SIGNING_TIMESTAMP_URL` auf einen kompatiblen
Authenticode-Zeitstempeldienst mit HTTP-URL zeigen. Dann ist ein Zeitstempel für
jede Signatur Pflicht. Ohne diesen Dienst können alte Signaturen nach Ablauf des
Zertifikats ungültig werden. Rechtzeitig vor Ablauf einen Zertifikatswechsel planen.

## Lokal ohne Signierung testen

Mit Git, PowerShell 7.6 und .NET-10-SDK im Checkout ausführen.

```powershell
$ziel = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
pwsh -NoProfile -File ./Module/System/Werkzeuge/Build-Release.ps1 -Tag v0.24 -OutputDirectory $ziel
```

Der Build verwendet ausschliesslich den letzten Git-Commit. Für den ersten Build
werden die NuGet-Abhängigkeiten benötigt. Lokale Änderungen vorher committen.
Die lokale ZIP trägt den Zusatz `-unsigned`. Das Skript überschreibt keine Pakete.
Die Kampfsimulationen gehören nicht zu diesem Ablauf.
