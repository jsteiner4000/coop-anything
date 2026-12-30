using System;
using System.Diagnostics;
using System.IO;
using System.Management;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

static class Program
{
    [DllImport("winmm")] static extern uint timeBeginPeriod(uint ms);
    [DllImport("user32", CharSet = CharSet.Unicode)] static extern int MessageBox(IntPtr owner, string text, string title, uint type);

    static string Option(string[] a, string name, string standard) { int i = Array.IndexOf(a, name); return i >= 0 && i + 1 < a.Length ? a[i + 1] : standard; }

    // Das Menü liest jederzeit mit: erst daneben schreiben, dann austauschen.
    static bool Write(string path, string text)
    {
        try { File.WriteAllText(path + ".neu", text); if (File.Exists(path)) File.Replace(path + ".neu", path, null); else File.Move(path + ".neu", path); return true; }
        catch (IOException) { return false; }
        catch (UnauthorizedAccessException) { return false; }
    }
    static string Read(string path) { try { return File.Exists(path) ? File.ReadAllText(path) : ""; } catch (IOException) { return ""; } }

    static int Main(string[] a)
    {
        string mode = a.Length > 0 ? a[0] : "play";
        if (mode == "selftest") return SelfTest.Run();
        if (mode == "serve") return Serve(Option(a, "--dir", "."), int.Parse(Option(a, "--pid", "0")), a);
        if (mode != "play") { Console.WriteLine("KoopTunnel [play] | selftest | serve --dir <ordner> --pid <spiel> [--dll <steam_api64.dll>]"); return 1; }
        bool first;
        using (new Mutex(true, "SurrounDeadKoop", out first))
        {
            if (!first) return 0;
            try { return Play(); }
            catch (Exception e) { MessageBox(IntPtr.Zero, "Koop konnte nicht starten:\n" + e.Message, "SurrounDead Koop", 0x10); return 2; }
        }
    }

    // Womit das Spiel gerade läuft, etwa -dx11 oder -vulkan aus der Startauswahl von Steam
    static string GameArguments()
    {
        using (var found = new ManagementObjectSearcher("SELECT CommandLine FROM Win32_Process WHERE Name='SurrounDead-Win64-Shipping.exe'").Get())
            foreach (var p in found) return Arguments(p["CommandLine"] as string);
        return "";
    }
    public static string Arguments(string line)
    {
        if (string.IsNullOrEmpty(line)) return "";
        int end = line[0] == '"' ? line.IndexOf('"', 1) + 1 : line.IndexOf(' ');
        return end > 0 ? line.Substring(end).Trim() : "";
    }

    // Aufgerufen vom Knopf „Co-op“ im normal gestarteten Spiel: warten, bis es zu ist, Spielstände sichern, im Koop-Modus neu starten.
    static int Play()
    {
        string win64 = Path.GetFullPath(Path.Combine(AppDomain.CurrentDomain.BaseDirectory, @"..\..\..")), game = Path.GetFullPath(win64 + @"\..\..\..");
        string dir = Path.Combine(game, "Koop"), exe = Path.Combine(win64, "SurrounDead-Win64-Shipping.exe");
        if (!File.Exists(exe)) throw new FileNotFoundException("SurrounDead wurde nicht gefunden: " + exe);
        Directory.CreateDirectory(dir);
        string arguments = GameArguments();
        File.Delete(Path.Combine(dir, "befehl.txt"));
        File.WriteAllText(Path.Combine(dir, "tunnel.txt"), "starting\n\n"); // darauf wartet das Spiel, bevor es sich schließt
        for (int i = 0; Process.GetProcessesByName("SurrounDead-Win64-Shipping").Length > 0; i++)
        {
            if (i == 240) throw new TimeoutException("SurrounDead läuft noch. Bitte schließen und noch einmal versuchen.");
            Thread.Sleep(250);
        }
        string saved = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), @"SurrounDead\Saved");
        Backup.Run(saved, Path.Combine(dir, "Sicherungen"));
        Backup.RemoveFakeWorld(saved);
        var start = new ProcessStartInfo(exe, arguments + " -nosteam -MULTIHOME=127.0.0.1") { WorkingDirectory = win64, UseShellExecute = false };
        start.EnvironmentVariables["KOOP_DIR"] = dir;
        using (var p = Process.Start(start))
            return Serve(dir, p.Id, new[] { "--dll", Path.Combine(game, @"Engine\Binaries\ThirdParty\Steamworks\Steamv157\Win64\steam_api64.dll") });
    }

    // Läuft unsichtbar mit und beendet sich mit dem Spiel.
    static int Serve(string dir, int pid, string[] a)
    {
        string state = Path.Combine(dir, "tunnel.txt"), command = Path.Combine(dir, "befehl.txt");
        try
        {
            var game = Process.GetProcessById(pid);
            Service service = null; ITransport transport; ILobby lobby; SteamTransport steam = null;
            if (Option(a, "--transport", "steam") == "udp") { var u = new UdpTransport(int.Parse(Option(a, "--port", "9000"))); transport = u; lobby = u; }
            else { steam = new SteamTransport(Path.GetFullPath(Option(a, "--dll", "steam_api64.dll")), id => service.Allows(id)); transport = steam; lobby = steam; }
            timeBeginPeriod(1);
            using (steam)
            using (service = new Service(transport, lobby, 7777, 7788))
            {
                string done = Read(command), shown = null; long next = 0, lobbyNext = 0; var watch = Stopwatch.StartNew(); string report = "";
                while (true)
                {
                    if (steam != null) steam.Dispatch();
                    service.Pump();
                    if (watch.ElapsedMilliseconds >= next)
                    {
                        next = watch.ElapsedMilliseconds + 250;
                        if (game.HasExited) return 0;
                        string c = Read(command);
                        if (c != done && c.EndsWith("\n")) { done = c; service.Command(c.Substring(c.IndexOf(' ') + 1).Trim()); lobbyNext = 0; }
                        if (watch.ElapsedMilliseconds >= lobbyNext || !report.StartsWith(service.Status + "\n")) { lobbyNext = watch.ElapsedMilliseconds + 2000; report = service.Report(); }
                        if (report != shown && Write(state, report)) shown = report;
                    }
                    Thread.Sleep(1);
                }
            }
        }
        catch (Exception e) { Write(state, "error " + e.Message.Replace('\n', ' ') + "\n\n"); return 2; }
    }
}
