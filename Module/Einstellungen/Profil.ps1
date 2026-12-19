#requires -Version 7.6
$script:Root = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../..'))
$script:Config = Join-Path $PSScriptRoot 'Konfiguration'
$script:Defaults = Get-Content (Join-Path $script:Config 'Standard.json') -Raw -Encoding utf8 | ConvertFrom-Json -AsHashtable
$storage = [Environment]::GetFolderPath('LocalApplicationData', 'DoNotVerify')
if (-not $storage) { $storage = [Environment]::GetFolderPath('UserProfile') }
$script:ProfilePath = Join-Path $storage 'SBB-JRPG/Einstellungen.json'

# Alle Spielmodule teilen dieses Sitzungsobjekt, auch nach einem Modulimport.
# Der Teststarter erhält Standardwerte und schreibt kein persönliches Profil.
function Get-JrpgSession {
    $key = 'SBB.JRPG.024.' + $script:Root
    $session = [AppDomain]::CurrentDomain.GetData($key)
    if ($null -eq $session) {
        $session = @{
            Options = @{} + $script:Defaults
            Catalog = Get-Content (Join-Path $script:Config 'Optionen.json') -Raw -Encoding utf8 | ConvertFrom-Json -AsHashtable
            ProfilePath = $script:ProfilePath
            Active = 'PowerShell'
            Buffer = [Text.StringBuilder]::new()
            Memory = @{}
            ProfileEnabled = $false
            LastWrite = ''
            Notice = ''
        }
        [AppDomain]::CurrentDomain.SetData($key,$session)
    }
    return $session
}

function Initialize-JrpgPreferences {
    $session = Get-JrpgSession
    $session.ProfileEnabled = $true
    $session.Damaged = $false
    $session.Memory.Clear()
    $session.LastWrite = ''
    $session.Notice = ''
    $session.Options.Clear()
    foreach ($key in $script:Defaults.Keys) { $session.Options[$key] = $script:Defaults[$key] }
    if (Test-Path -LiteralPath $script:ProfilePath) {
        try {
            $raw = Get-Content -LiteralPath $script:ProfilePath -Raw -Encoding utf8 -ErrorAction Stop
            $old = ConvertFrom-Json -InputObject $raw -AsHashtable -DateKind String -ErrorAction Stop
            # Ältere Profile können einzelne Felder vermissen.
            $candidate = @{} + $script:Defaults
            foreach ($key in $script:Defaults.Keys) {
                if ($old.Contains($key)) { $candidate[$key] = $old[$key] }
            }
            $schema = Join-Path $script:Config 'Einstellungen.schema.json'
            if (-not (Test-Json -Json ($candidate | ConvertTo-Json) -SchemaFile $schema -ErrorAction Stop)) { throw 'Profil ungültig.' }
            foreach ($key in $candidate.Keys) { $session.Options[$key] = $candidate[$key] }
        } catch {
            $session.Notice = 'Einstellungen ungültig. Standardwerte geladen.'
            $session.Damaged = $true
        }
    }
    return $session
}

function Save-JrpgPreferences {
    $session = Get-JrpgSession
    if (-not $session.ProfileEnabled) { return }
    $tmp = $script:ProfilePath + '.' + [guid]::NewGuid() + '.tmp'
    try {
        [void][IO.Directory]::CreateDirectory((Split-Path $script:ProfilePath))
        if ($session.Damaged -and [IO.File]::Exists($script:ProfilePath)) {
            [IO.File]::Copy($script:ProfilePath,$script:ProfilePath + '.' + [guid]::NewGuid() + '.bak')
            $session.Damaged = $false
        }
        $text = ConvertTo-Json -InputObject $session.Options -Depth 4
        [IO.File]::WriteAllText($tmp,$text)
        [IO.File]::Move($tmp,$script:ProfilePath,$true)
    } catch {
        $session.Notice = 'Profil nicht beschreibbar. Änderungen gelten nur für diese Sitzung.'
    } finally {
        if ([IO.File]::Exists($tmp)) { [IO.File]::Delete($tmp) }
    }
}

function Reset-JrpgPreferences {
    $session = Get-JrpgSession
    foreach ($key in $script:Defaults.Keys) { $session.Options[$key] = $script:Defaults[$key] }
    $session.Memory.Clear()
    Save-JrpgPreferences
}

function Write-JrpgDiagnostic([string]$Code) {
    $session = Get-JrpgSession
    if ($session.Options.Log -ne 'Ein') { return }
    try {
        $file = Join-Path (Split-Path $script:ProfilePath) 'Diagnose.log'
        if ([IO.File]::Exists($file) -and (Get-Item $file).Length -gt 262144) { [IO.File]::Move($file,"$file.old",$true) }
        [IO.File]::AppendAllText($file, ("{0:o}  {1}  {2}" -f (Get-Date),$session.Active,$Code) + [Environment]::NewLine)
    } catch { Write-Verbose $_.Exception.Message }
}
