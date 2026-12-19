#requires -Version 7.6
function Show-Settings {
    Show-JrpgOptions -OfflineForced:$script:ForceOffline
    # Der Startparameter hat Vorrang vor der gespeicherten Streckenquelle.
    $script:OfflineMode = $script:ForceOffline -or $script:Prefs.Source -eq 'Offline'
}
