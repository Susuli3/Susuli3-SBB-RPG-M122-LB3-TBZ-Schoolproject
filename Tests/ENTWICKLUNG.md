# Optionale Entwicklungswerkzeuge

Spiel und native Selbsttests benötigen nur PowerShell 7.6. Die folgenden Werkzeuge sind freiwillig, nicht gebündelt und werden nicht automatisch installiert.

```powershell
# Falls noch nicht vorhanden, nur auf dem Entwicklungsrechner installieren:
Install-Module PSScriptAnalyzer -Scope CurrentUser
Install-Module Pester -Scope CurrentUser

# Statische Prüfung (Altcode kann weiterhin Hinweise erzeugen):
Invoke-ScriptAnalyzer -Path . -Recurse -Severity Warning,Error

# Native Suite, ohne Pester:
.\SBB-JRPG-Tests.ps1 -SelfTest

# Pester-Integration, welche die native Suite in einem separaten Prozess ausführt:
Invoke-Pester -Path ./Tests/NativeSuite.Tests.ps1 -Output Detailed
```

Analyzer-Hinweise sind kein Anlass, blind den Code umzuschreiben. Fehlermeldungen und öffentliche Verträge prüfen, danach die native Suite erneut ausführen.
