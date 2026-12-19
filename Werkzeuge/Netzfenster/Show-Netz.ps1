#requires -Version 7.6
# Separater, nur lesender Betrachter. Keine Kopplung an den Spielstand.
param([ValidateSet('WPF','Avalonia')][string]$Framework = 'WPF')
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot '../../Module/Strecke/Strecke.psd1') -DisableNameChecking
$net = Get-WorldMapNetwork -Atlas
$rows = foreach ($stop in ($net.Stations.Values | Sort-Object Canton, Name)) {
    $links = foreach ($id in $stop.Neighbours.Keys) { $net.Stations[$id].Name }
    "$($stop.Canton)    /    $($stop.Name)    /    $($stop.Region)    /    $($links -join ', ')"
}
if ($Framework -eq 'WPF') {
    if (-not $IsWindows) { throw 'Das WPF-Fenster benötigt Windows.' }
    Add-Type -AssemblyName PresentationFramework
    $markup = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'Netz.xaml') -Raw -Encoding utf8
    $window = [Windows.Markup.XamlReader]::Parse($markup)
    $list = $window.FindName('Stations')
    $list.ItemsSource = [string[]]$rows
    $window.Add_Loaded({ [void]$list.Focus() })
    $window.Add_PreviewKeyDown({ param($sender,$eventArgs)
        if ($eventArgs.Key.ToString() -eq 'Escape') { $sender.Close() }
    })
    [void]$window.ShowDialog()
    return
}

# Avalonia benötigt die Bibliotheken für das lokale Betriebssystem.
$lib = Join-Path $PSScriptRoot 'lib'
if (-not (Test-Path (Join-Path $lib 'Avalonia.Desktop.dll'))) {
    throw 'Avalonia fehlt. Siehe Werkzeuge/Netzfenster/README.md.'
}
foreach ($dll in (Get-ChildItem -LiteralPath $lib -Filter '*.dll' -File)) {
    try {
        [void][Reflection.AssemblyName]::GetAssemblyName($dll.FullName)
        [void][Reflection.Assembly]::LoadFrom($dll.FullName)
    }
    catch [BadImageFormatException] { continue } # Native Bibliotheken lädt Avalonia.
}
$builder = [Avalonia.AppBuilder]::Configure[Avalonia.Application]()
[void][Avalonia.AppBuilderDesktopExtensions]::UsePlatformDetect($builder)
[void]$builder.SetupWithoutStarting()
$app = [Avalonia.Application]::Current
$app.Styles.Add([Avalonia.Themes.Fluent.FluentTheme]::new($null))
$app.RequestedThemeVariant = [Avalonia.Styling.ThemeVariant]::Dark
$markup = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'Netz.axaml') -Raw -Encoding utf8
$window = [Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Load($markup, $null, $null, $null, $false)
$list = $window.Content.Children[2]
$list.ItemsSource = [string[]]$rows
$exitSignal = [Threading.CancellationTokenSource]::new()
try {
    $window.Add_Closed({ $exitSignal.Cancel() })
    $window.Add_KeyDown({ param($sender,$eventArgs)
        if ($eventArgs.Key.ToString() -eq 'Escape') { $sender.Close() }
    })
    $window.Show()
    [void]$list.Focus()
    [Avalonia.Threading.Dispatcher]::UIThread.MainLoop($exitSignal.Token)
}
finally { $exitSignal.Dispose() }
