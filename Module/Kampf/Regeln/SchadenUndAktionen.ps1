#requires -Version 7.6
<#
SchadenUndAktionen.ps1 - Schaden und Kampfaktionen
Enthaelt Schaden, Angriff, Entgleisung, Essen, Verteidigung und Rückzug.

Diese Implementierungsdatei wird von Regeln.psm1 dot-sourced.
Sie ist kein eigenstaendiges PowerShell-Modul und wird nicht direkt gestartet.
#>

# Add-TrainDamage: Rechnet Schaden, Schutz und Überfüllungs-Effekte ein; ändert NUR HP, nicht Angriff.
function Add-TrainDamage($Victim, [int]$Amount, [int]$StagePenalty = 0, [int]$WagonIndex = -1) {
    $amount = [Math]::Max(0, $Amount - $StagePenalty)
    if ($Victim.Guard) {
        $amount = [int][Math]::Ceiling($amount / 2.0)
        $Victim.Guard = $false
    }
    if ((Get-Stats $Victim).Overcrowded -gt 0) {
        $amount = [int][Math]::Ceiling($amount * 1.15)
    }
    return (Add-WagonDamage $Victim $amount $WagonIndex)
}


# Invoke-TrainAttack: Berechnet einen normalen Angriff, einschliesslich Baustellen-/Verspätungs-Debuffs.
function Invoke-TrainAttack {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [ValidateNotNull()] [pscustomobject] $Attacker,
        [Parameter(Mandatory)] [ValidateNotNull()] [pscustomobject] $Victim,
        [Parameter(Mandatory)] [ValidateNotNull()] [pscustomobject] $Stage,
        [int] $AttackPercentage = 100,
        [ValidateRange(65, 95)] [int] $DamageRoll
    )
    $power = (Get-Stats $Attacker).Attack

    # Temporäre Wagenfähigkeiten ändern nur den Klassenanteil der Attacke.
    # Sie beeinflussen weder normale Wagen-HP noch die Passagieranzahl.
    if ([int]$Attacker.VIPBoostAttacks -gt 0) {
        $secondClassAttack = Get-ClassAttack $Attacker 'Second'
        $power += [int][Math]::Floor($secondClassAttack * 0.30)
        $Attacker.VIPBoostAttacks = [int]$Attacker.VIPBoostAttacks - 1
    }
    if ([int]$Attacker.FirstClassDisruptionAttacks -gt 0) {
        $firstClassAttack = Get-ClassAttack $Attacker 'First'
        $power = [Math]::Max(1, $power - [int][Math]::Ceiling($firstClassAttack * 0.30))
        $Attacker.FirstClassDisruptionAttacks = [int]$Attacker.FirstClassDisruptionAttacks - 1
    }

    # Spielerangriffe behalten immer 100% ihres berechneten Angriffswerts.
    # Gegnerangriffe koennen im Kampfablauf an die Spielerstufe angepasst
    # werden. Standardwert 100 bewahrt bisherige direkte Funktionsaufrufe.
    $percentage = Limit-GameValue $AttackPercentage 1 100
    $power = [Math]::Max(1, [int][Math]::Floor($power * $percentage / 100.0))
    if ($Stage.Construction) {
        $power = [Math]::Max(1, [int][Math]::Floor($power * 0.85))
    }
    if ([int]$Stage.Delay -ge 3) {
        $power = [Math]::Max(1, [int][Math]::Floor($power * 0.90))
    }
    if (-not $PSBoundParameters.ContainsKey('DamageRoll')) {
        $DamageRoll = Get-GameRandomNumber 65 95
    }
    $damage = [Math]::Max(2, [int][Math]::Floor($power * $DamageRoll / 100.0))
    $dealt = Add-TrainDamage $Victim $damage 0
    return ((Get-GameText 'SchadenUndAktionen.0GreiftAn1HpSchaden') -f $Attacker.Name,$dealt)
}


# Invoke-TrainHealing: Verbraucht Essen und heilt, ohne Fahrgäste zu erzeugen.
# Die Prüfung auf vorhandenes Essen erfolgt auch im CLI, damit ein ungültiger
# Versuch keinen Kampfzug kostet. Die Regel selbst prüft das ebenfalls.
function Invoke-TrainHealing($Train) {
    if ([int]$Train.Food -le 0) { return (Get-GameText 'SchadenUndAktionen.KeinEssenVorhanden') }
    $Train.Food--
    [void](Add-WagonHealing $Train 20)
    return (Get-GameText 'SchadenUndAktionen.Essen20HpBisMaximum')
}


# Invoke-TrainDefense: Schutz gilt für den nächsten eingehenden Treffer.
# Add-TrainDamage halbiert diesen Treffer und entfernt danach den Schutz.
function Invoke-TrainDefense($Train) {
    $Train.Guard = $true
    return (Get-GameText 'SchadenUndAktionen.DefensiveHaltungNachsterTrefferHalbiert')
}


# Stop-BattleRetreat: Beendet den Kampf ohne Belohnung und setzt die Fahrt zurück.
# Entgleiste Wagen werden angehängt; verlorene Passagiere bleiben verloren.
# Die CLI ist für Meldung, Ereignislog und anschliessendes Speichern zuständig.
function Stop-BattleRetreat($Game) {
    Restore-Wagons $Game.Player
    $Game.Battle = $null
    $Game.InRun = $false
    $Game.StageIndex = 0
    return (Get-GameText 'SchadenUndAktionen.RuckzugKampfOhneBelohnungAbgebrochen')
}
