// Kleiner Windows-Einstieg für .NET Framework 4.8. Spiel und Prüfung bleiben in PowerShell.
// Der Start erfolgt ohne erhöhte Rechte und mit den geltenden Windows-Richtlinien.
using System;
using System.Diagnostics;
using System.IO;
using System.Net;
using System.Security.Cryptography;
using System.Security.Cryptography.Pkcs;
using System.Security.Cryptography.X509Certificates;
using System.Text;
using System.Windows.Forms;

internal static class Spielstart
{
    const string Titel = "SBB JRPG";
    const string Repo = "Susuli3/Susuli3-SBB-RPG-M122-LB3-TBZ-Schoolproject";
    static readonly string Ordner = AppDomain.CurrentDomain.BaseDirectory;
    static string Pfad(string name) { return Path.Combine(Ordner, name); }

    static string Hash(byte[] data)
    {
        using (var sha = SHA256.Create())
            return BitConverter.ToString(sha.ComputeHash(data)).Replace("-", "");
    }

    static bool Fragen(string text)
    {
        return MessageBox.Show(text, Titel, MessageBoxButtons.YesNo, MessageBoxIcon.Question,
                               MessageBoxDefaultButton.Button2) == DialogResult.Yes;
    }

    static string PowerShell()
    {
        // Niemals eine gleichnamige Datei aus dem Download-Verzeichnis starten.
        string[] orte = {
            Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), @"PowerShell\7"),
            Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), @"Microsoft\WindowsApps")
        };
        foreach (string ort in orte)
        {
            string exe = Path.Combine(ort, "pwsh.exe");
            if (!File.Exists(exe)) continue;
            var info = new ProcessStartInfo(exe,
                "-NoLogo -NoProfile -NonInteractive -Command \"if ($PSVersionTable.PSVersion -lt [version]'7.6') { exit 1 }\"")
                { UseShellExecute = false, CreateNoWindow = true, WorkingDirectory = Environment.SystemDirectory };
            using (var test = Process.Start(info))
                if (test.WaitForExit(15000) && test.ExitCode == 0) return exe;
        }
        return null;
    }

    static bool Vorhanden(StoreName name, X509Certificate2 cert)
    {
        foreach (StoreLocation ort in new[] { StoreLocation.CurrentUser, StoreLocation.LocalMachine })
        {
            using (var store = new X509Store(name, ort))
            {
                store.Open(OpenFlags.ReadOnly);
                foreach (var entry in store.Certificates)
                    if (Hash(entry.RawData) == Hash(cert.RawData)) return true;
            }
        }
        return false;
    }

    // Nur auf ausdrücklichen Wunsch, nach Abgleich mit dem offiziellen Release.
    static void Eintragen(StoreName name, X509Certificate2 cert)
    {
        using (var store = new X509Store(name, StoreLocation.CurrentUser))
        {
            store.Open(OpenFlags.ReadWrite);
            store.Add(cert);
        }
    }

    static bool Freigabe(X509Certificate2 cert, string exeHash)
    {
        bool root = Vorhanden(StoreName.Root, cert);
        bool publisher = Vorhanden(StoreName.TrustedPublisher, cert);
        if (root && publisher) return true;

        if (!Fragen("Erste Einrichtung für dieses Windows-Konto\n\n" +
            "Das Spiel verwendet ein eigenes Signaturzertifikat. Möchtest du die Herkunft " +
            "einmal über GitHub prüfen? Es wird nur die öffentliche Release-Seite abgefragt.\n\n" +
            "Noch wird kein Zertifikat installiert. Nein beendet den Start.")) return false;

        // Der Download allein darf kein Vertrauen in ein neues Zertifikat begründen.
        string pin = Hash(cert.RawData);
        string url = "https://api.github.com/repos/" + Repo + "/releases/tags/" + Build.Tag;
        var request = (HttpWebRequest)WebRequest.Create(url);
        request.UserAgent = "SBB-JRPG-Spielstart";
        request.AllowAutoRedirect = false;
        request.Timeout = request.ReadWriteTimeout = 15000;
        using (var response = (HttpWebResponse)request.GetResponse())
        using (var reader = new StreamReader(response.GetResponseStream()))
        {
            string text = reader.ReadToEnd();
            if (response.StatusCode != HttpStatusCode.OK ||
                !text.Contains("SBB-Zertifikat-SHA256=" + pin) ||
                !text.Contains("SBB-Start-SHA256=" + exeHash))
                throw new Exception("Die Freigabe auf GitHub stimmt nicht mit diesem Download überein.");
        }

        if (!Fragen("GitHub bestätigt Starter und Zertifikat für " + Build.Tag.Split('-')[0] + ".\n\n" +
            "Dem Herausgeber SBB-JRPG-Release für dein Windows-Konto vertrauen?\n\n" +
            "Windows speichert das öffentliche Zertifikat bei den vertrauenswürdigen " +
            "Stammzertifizierungsstellen und Herausgebern. Dies gilt auch für andere mit " +
            "diesem Zertifikat signierte Programme. Windows kann nochmals nachfragen.\n\n" +
            "Nein beendet den Start ohne Änderung.")) return false;

        if (!root) Eintragen(StoreName.Root, cert);
        if (!publisher) Eintragen(StoreName.TrustedPublisher, cert);
        return true;
    }

    static void PruefeEintrag(string[] lines, string name, string expected)
    {
        if (Array.IndexOf(lines, expected + "  " + name) < 0)
            throw new Exception(name + " gehört nicht zu dieser Ausgabe. Bitte neu entpacken.");
    }

    [STAThread]
    static int Main()
    {
        try
        {
            if (!File.Exists(Pfad("Start.ps1")) || !File.Exists(Pfad(@"Module\System\Paket.p7m")))
                throw new Exception("Entpacke das gesamte Spiel in einen neuen Ordner und öffne es dort.");
            // Den Einstieg vor dem ersten PowerShell-Aufruf gegen die signierte Liste prüfen.
            var cms = new SignedCms();
            cms.Decode(File.ReadAllBytes(Pfad(@"Module\System\Paket.p7m")));
            cms.CheckSignature(true);
            if (cms.SignerInfos.Count != 1) throw new Exception("Unbekannte Signatur.");
            var cert = cms.SignerInfos[0].Certificate;
            if (cert == null || Hash(cert.RawData) != Build.Pin || DateTime.Now < cert.NotBefore ||
                DateTime.Now > cert.NotAfter) throw new Exception("Ungültiges oder abgelaufenes Zertifikat.");

            string[] lines = Encoding.UTF8.GetString(cms.ContentInfo.Content).Split('\n');
            string exeHash = Hash(File.ReadAllBytes(Application.ExecutablePath));
            PruefeEintrag(lines, "Spiel starten.exe", exeHash);
            PruefeEintrag(lines, "Start.ps1", Hash(File.ReadAllBytes(Pfad("Start.ps1"))));

            string exe = PowerShell();
            if (exe == null)
            {
                if (Fragen("PowerShell 7.6 oder neuer fehlt. Die Installationsanleitung von Microsoft öffnen?"))
                    Process.Start("https://learn.microsoft.com/de-de/powershell/scripting/install/installing-powershell-on-windows");
                return 1;
            }
            if (!Freigabe(cert, exeHash)) return 1;
            var info = new ProcessStartInfo(exe, "-NoLogo -NoProfile -File \"" + Pfad("Start.ps1") + "\"")
                { UseShellExecute = false, WorkingDirectory = Ordner };
            using (var game = Process.Start(info))
            {
                game.WaitForExit();
                if (game.ExitCode != 0) throw new Exception("Start fehlgeschlagen. Entpacke die aktuelle Ausgabe in " +
                    "einen neuen Ordner. Bei einer gesperrten Ausführung frage die IT.");
            }
            return 0;
        }
        catch (Exception problem)
        {
            MessageBox.Show("Das Spiel konnte nicht starten.\n\n" + problem.Message,
                            Titel, MessageBoxButtons.OK, MessageBoxIcon.Warning);
            return 1;
        }
    }
}
