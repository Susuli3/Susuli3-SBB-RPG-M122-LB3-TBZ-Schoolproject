#requires -Version 7.6
using namespace System.Security.Cryptography.X509Certificates
<#
.SYNOPSIS
    Einmalige Einrichtung auf dem eigenen Windows-PC mit der GitHub CLI.
    Ohne -Thumbprint entsteht ein neues Zertifikat erst nach Bestätigung.
    Keine Datei, kein Passwort und kein privater Schlüssel landen im Repository.
#>
[CmdletBinding()]
param(
    [ValidatePattern('^[0-9A-Fa-f]{40}$')]
    [string]$Thumbprint
)
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
if (-not $IsWindows) { throw 'PowerShell 7.6 unter Windows erforderlich.' }
$repo = 'Susuli3/Susuli3-SBB-RPG-M122-LB3-TBZ-Schoolproject'
$gh = (Get-Command gh.exe -CommandType Application).Source

# Secrets nur über Standardeingabe übertragen. Kein Passwort in der Prozessliste.
function Set-EnvironmentSecret([string]$Name, [string]$Value) {
    $start = [Diagnostics.ProcessStartInfo]::new($gh)
    $start.UseShellExecute = $false
    $start.RedirectStandardInput = $true
    foreach ($part in 'secret','set',$Name,'--env','release','--repo',$repo) {
        $start.ArgumentList.Add($part)
    }
    $process = [Diagnostics.Process]::Start($start)
    try {
        $process.StandardInput.Write($Value)
        $process.StandardInput.Close()
        $process.WaitForExit()
        if ($process.ExitCode -ne 0) { throw "Übertragung von $Name fehlgeschlagen." }
    } finally { $process.Dispose() }
}

& $gh auth status --hostname github.com
$settings = & $gh api "repos/$repo/environments/release" | ConvertFrom-Json
if ('required_reviewers' -notin $settings.protection_rules.type -or
    -not $settings.deployment_branch_policy.custom_branch_policies) {
    throw 'Zuerst in der Umgebung release die Freigabe und die Tag-Regel einrichten.'
}
$rules = & $gh api "repos/$repo/environments/release/deployment-branch-policies" | ConvertFrom-Json
if ($rules.total_count -ne 1 -or $rules.branch_policies[0].type -ne 'tag' -or
    $rules.branch_policies[0].name -cne 'v*') {
    throw 'Für release genau eine Regel vom Typ Tag mit Muster v* einrichten.'
}
if ($Thumbprint) {
    $cert = Get-Item -LiteralPath "Cert:\CurrentUser\My\$Thumbprint"
    $usage = @($cert.Extensions['2.5.29.37'].EnhancedKeyUsages | ForEach-Object Value)
    if (-not $cert.HasPrivateKey -or $cert.Subject -ne $cert.Issuer -or
        $cert.NotAfter -le (Get-Date) -or $cert.NotBefore -gt (Get-Date) -or
        $cert.Extensions['2.5.29.19'].CertificateAuthority -or
        $usage.Count -ne 1 -or $usage[0] -ne '1.3.6.1.5.5.7.3.3') {
        throw 'Gültiges selbstsigniertes Code-Signing-Zertifikat mit privatem Schlüssel nötig.'
    }
    Write-Host "Vorhandenes Zertifikat: $($cert.Subject) / $Thumbprint"
} else {
    $existing = @(Get-ChildItem Cert:\CurrentUser\My -CodeSigningCert |
        Where-Object Subject -eq 'CN=SBB-JRPG-Release')
    if ($existing.Count) {
        $existing | Format-Table Subject, Thumbprint, NotAfter | Out-Host
        throw 'Zertifikat vorhanden. Mit -Thumbprint gezielt wiederverwenden.'
    }
    Write-Host 'Neues, projektbezogenes Zertifikat in Cert:\CurrentUser\My erstellen.'
}
Write-Host "Ziel: github.com/$repo / Umgebung release"
Write-Host 'Die beiden Signing-Secrets und der öffentliche Fingerabdruck werden gesetzt oder ersetzt.'
if ((Read-Host 'Zum Bestätigen RELEASE eingeben') -cne 'RELEASE') { throw 'Abgebrochen.' }
if (-not $Thumbprint) {
    $options = @{
        Type = 'CodeSigningCert'
        Subject = 'CN=SBB-JRPG-Release'
        KeyAlgorithm = 'RSA'
        KeyLength = 3072
        HashAlgorithm = 'SHA256'
        KeyExportPolicy = 'Exportable'
        CertStoreLocation = 'Cert:\CurrentUser\My'
        NotAfter = (Get-Date).AddYears(2)
    }
    $cert = New-SelfSignedCertificate @options
}

$pin = $cert.GetCertHashString('SHA256')
Write-Host "Lokaler Thumbprint für erneute Einrichtung: $($cert.Thumbprint)"
Write-Host "SHA-256 für den unabhängigen Vergleich: $pin"
Write-Host "Gültig bis: $($cert.NotAfter)"
$pfx = $null
$password = [Convert]::ToHexString([Security.Cryptography.RandomNumberGenerator]::GetBytes(32))
try {
    $pfx = $cert.Export([X509ContentType]::Pfx, $password)
    Set-EnvironmentSecret 'SIGNING_CERTIFICATE' ([Convert]::ToBase64String($pfx))
    Set-EnvironmentSecret 'SIGNING_PASSWORD' $password
    & $gh variable set SIGNING_SHA256 --body $pin --env release --repo $repo
    Write-Host 'Signierung eingerichtet. Der lokale Vertrauensspeicher blieb unverändert.'
} finally {
    if ($pfx) { [Array]::Clear($pfx) }
    $password = $null
}
