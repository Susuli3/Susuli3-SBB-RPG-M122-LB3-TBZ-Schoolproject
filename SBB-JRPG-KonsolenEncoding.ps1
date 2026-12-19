#requires -Version 5.1
<#
SBB-JRPG-KonsolenEncoding.ps1 - UTF-8 fuer Windows PowerShell 5.1

Wird vom Spielstart und vom Teststart dot-sourced. Die PowerShell-Quelldateien
haben weiterhin UTF-8 mit BOM; die Konsolencodepage ist davon getrennt.
In der Windows-Konsole wird Codepage 65001 gesetzt und die Ein-/Ausgabe
auf UTF-8 abgestimmt. Hosts ohne normale Konsole (z.B. ISE) duerfen weiterlaufen.
#>

if ([Environment]::OSVersion.Platform -eq 'Win32NT') {
    if ($Host.Name -eq 'ConsoleHost') {
        # chcp veraendert die Codepage der Windows-Konsole fuer dieses Fenster.
        & chcp.com 65001 | Out-Null
    }

    $utf8 = [System.Text.UTF8Encoding]::new($false)
    $OutputEncoding = $utf8

    # Manche Hosts stellen keine normale Konsole bereit; das ist kein
    # Spielfehler. Wo moeglich, beide Richtungen ausdruecklich festlegen.
    try { [Console]::InputEncoding = $utf8 } catch { }
    try { [Console]::OutputEncoding = $utf8 } catch { }
}
