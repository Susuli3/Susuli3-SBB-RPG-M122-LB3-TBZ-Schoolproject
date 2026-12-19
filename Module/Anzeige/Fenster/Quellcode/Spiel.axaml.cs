using Avalonia;
using Avalonia.Controls;
using Avalonia.Controls.ApplicationLifetimes;
using Avalonia.Input;
using Avalonia.Interactivity;
using Avalonia.Markup.Xaml;
using Avalonia.Styling;
using Avalonia.Themes.Fluent;
using Avalonia.Threading;
using System.Text;
using System.Text.Json;

namespace Alpenfenster;

// Die Oberfläche erhält nur die gezeichneten Seiten. Spielregeln, Netzwerk
// und Speicherzugriffe bleiben vollständig im aufrufenden PowerShell-Prozess.
public sealed class Anwendung : Application
{
    [STAThread]
    public static int Main(string[] args)
    {
        Console.OutputEncoding = Console.InputEncoding = new UTF8Encoding(false);
        return AppBuilder.Configure<Anwendung>().UsePlatformDetect()
            .StartWithClassicDesktopLifetime(args);
    }

    public override void Initialize()
    {
        Styles.Add(new FluentTheme());
        RequestedThemeVariant = ThemeVariant.Dark;
    }

    public override void OnFrameworkInitializationCompleted()
    {
        if (ApplicationLifetime is IClassicDesktopStyleApplicationLifetime desktop)
            desktop.MainWindow = new Spiel();
        base.OnFrameworkInitializationCompleted();
    }
}

public record Nachricht(string Art, string Text, int Spalten, int Zeilen, string Fenster, bool Statistik, int Tempo);

public partial class Spiel : Window
{
    bool ending, confirmExit, waiting, entering;
    bool initialized, f11Down;
    WindowState restoreState = WindowState.Normal;
    public Spiel()
    {
        InitializeComponent();
        AddHandler(KeyDownEvent, OnKey, RoutingStrategies.Tunnel);
        AddHandler(KeyUpEvent, (_, e) => { if (e.Key == Key.F11) f11Down = false; }, RoutingStrategies.Tunnel);
        Deactivated += (_, _) => f11Down = false;
        Closed += (_, _) => Display.StopMotion();
        Closing += (_, e) =>
        {
            if (ending) return;
            e.Cancel = true;
            confirmExit = true;
            ShowPrompt();
        };
        Opened += (_, _) =>
        {
            Display.Focus();
            Console.WriteLine("BEREIT");
            _ = Task.Run(Pump);
        };
    }

    // Die Pipe blockiert nur den Hintergrundthread. Kein Zugriff auf die
    // Oberfläche ausserhalb des Avalonia-Dispatchers.
    async Task Pump()
    {
        try
        {
            while (Console.ReadLine() is string line)
            {
                var msg = JsonSerializer.Deserialize<Nachricht>(line);
                if (msg is null || msg.Art == "Ende") break;
                await Dispatcher.UIThread.InvokeAsync(() => Apply(msg));
            }
        }
        finally
        {
            await Dispatcher.UIThread.InvokeAsync(() => { ending = true; Close(); });
        }
    }

    string question = "";
    void Apply(Nachricht m)
    {
        // Nur das erste Bild legt den Startmodus fest. F11 gilt für die Sitzung.
        if (!initialized)
        {
            initialized = true;
            if (m.Fenster == "Vollbild") WindowState = WindowState.FullScreen;
        }
        if (m.Art == "Eingabe")
        {
            entering = true;
            question = m.Text;
            Answer.Text = "";
            ShowPrompt();
            return;
        }
        Display.Write(m.Text, m.Spalten, m.Zeilen, m.Statistik, m.Tempo);
        if (m.Art == "Taste") waiting = true;
    }

    void ShowPrompt()
    {
        Prompt.IsVisible = entering || confirmExit;
        Question.Text = confirmExit ? "Spiel wirklich schliessen?" : question;
        Hint.Text = confirmExit ? "J   Schliessen      Esc / Enter   Zurück" : "Enter   Übernehmen      Esc   Zurück";
        Answer.IsVisible = !confirmExit;
        if (entering && !confirmExit) Answer.Focus();
        else Display.Focus();
    }

    void OnKey(object? sender, KeyEventArgs e)
    {
        if (e.Key == Key.F11)
        {
            e.Handled = true;
            if (f11Down) return;
            f11Down = true;
            if (WindowState == WindowState.FullScreen) WindowState = restoreState;
            else
            {
                restoreState = WindowState;
                WindowState = WindowState.FullScreen;
            }
            return;
        }
        if (confirmExit)
        {
            e.Handled = true;
            if (e.Key == Key.J) { ending = true; Console.WriteLine("ENDE"); Close(); }
            else if (e.Key is Key.Escape or Key.Enter or Key.N) { confirmExit = false; ShowPrompt(); }
            return;
        }
        if (entering)
        {
            if (e.Key is not (Key.Enter or Key.Escape)) return;
            e.Handled = true;
            entering = false;
            var value = e.Key == Key.Enter ? Answer.Text ?? "" : "";
            Console.WriteLine("TEXT " + Convert.ToBase64String(Encoding.UTF8.GetBytes(value)));
            ShowPrompt();
            return;
        }
        if (e.Key == Key.F4 && e.KeyModifiers.HasFlag(KeyModifiers.Alt)) return;
        e.Handled = true;
        if (!waiting) return;
        if (e.Key is Key.PageUp or Key.PageDown && Display.Scroll(e.Key == Key.PageUp ? -1 : 1)) return;
        var name = e.Key switch
        {
            Key.Up => "UpArrow", Key.Down => "DownArrow", Key.Left => "LeftArrow",
            Key.Right => "RightArrow", Key.Space => "Spacebar", Key.Enter => "Enter",
            Key.PageUp => "PageUp", Key.PageDown => "PageDown", Key.Escape => "Escape",
            _ => e.Key.ToString()
        };
        if (!Enum.TryParse<ConsoleKey>(name, out var code)) return;
        var mods = (e.KeyModifiers.HasFlag(KeyModifiers.Shift) ? 1 : 0)
                 | (e.KeyModifiers.HasFlag(KeyModifiers.Alt) ? 2 : 0)
                 | (e.KeyModifiers.HasFlag(KeyModifiers.Control) ? 4 : 0);
        waiting = false;
        Console.WriteLine($"KEY {(int)code} {mods}");
    }
}
