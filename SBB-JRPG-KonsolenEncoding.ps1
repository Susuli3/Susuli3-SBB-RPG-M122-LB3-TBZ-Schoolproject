#requires -Version 7.6
<#
PowerShell 7.6 verwendet bereits UTF-8 ohne BOM fuer neue Textdateien.
Diese Konfiguration stellt nur bei vorhandenem Konsolenhost die Aus-/Eingabe
sicher und funktioniert auch ohne chcp.com auf Linux/macOS.
#>
$utf8 = [System.Text.UTF8Encoding]::new($false)
$OutputEncoding = $utf8
try { [Console]::InputEncoding = $utf8 } catch { }
try { [Console]::OutputEncoding = $utf8 } catch { }
