#requires -Version 7.6
# Gemeinsame Assertions für Selbsttests und Demo.

# ---------- Automatisierte Tests ----------
# Die Tests pruefen Spielregeln und Persistenz mit der Offline-Strecke.
# Sie pruefen bewusst keine reale HTTP-Erreichbarkeit.
function Assert-True([bool]$Condition, [string]$Message) {
    if (-not $Condition) { throw ('SELBSTTEST FEHLGESCHLAGEN: ' + $Message) }
    Write-GameMessage ('    [OK] ' + $Message)
}
# ---------- Noninteractive mechanic demonstration (v0.12) ----------
# Demo verwendet die echten Spielmodule, nicht eine zweite Modellimplementation.
# Alle Zufallsentscheidungen mit Testwerten werden explizit vorgegeben.
function Assert-Demo([bool]$Condition, [string]$Description) {
    if (-not $Condition) { throw ('DEMO NICHT MEHR AKTUELL: ' + $Description) }
    Write-GameMessage ('    [OK] ' + $Description)
}
