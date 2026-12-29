using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Net;
using System.Reflection;
using System.Security.Cryptography;
using System.Text.RegularExpressions;
using System.Threading;
using Microsoft.Win32;

// Legt Koop in den Spielordner und entfernt es wieder. Ändert keine Datei des Spiels.
class Setup
{
    const string AppId = "1645820";
    const string LoaderUrl = "https://github.com/UE4SS-RE/RE-UE4SS/releases/download/v4.0.0/UE4SS_v4.0.0.zip";
    const string LoaderHash = "251ad0d1381a241750e036f5918cbf2b5d7ec58ebc608cb2dd09d459d0c81e45";

    readonly string game, win64, loader, mods, koop, marker;
    readonly Action<string> say;

    public Setup(string gameFolder, Action<string> report)
    {
        say = report; game = gameFolder;
        win64 = Path.Combine(game, @"SurrounDead\Binaries\Win64");
        loader = Path.Combine(win64, "ue4ss"); mods = Path.Combine(loader, "Mods"); koop = Path.Combine(mods, "Koop");
        marker = Path.Combine(loader, "von-koop-installiert.txt");
        if (!File.Exists(Path.Combine(win64, "SurrounDead-Win64-Shipping.exe"))) throw new InvalidOperationException("SurrounDead ist nicht vollständig installiert. Bitte zuerst in Steam installieren.");
    }

    public bool Installed { get { return Directory.Exists(koop); } }
    public string Backups { get { return Path.Combine(game, @"Koop\Sicherungen"); } }

    public static string FindGame()
    {
        var steam = Registry.GetValue(@"HKEY_CURRENT_USER\Software\Valve\Steam", "SteamPath", null) as string;
        string list = steam == null ? null : Path.Combine(steam, @"steamapps\libraryfolders.vdf");
        if (list == null || !File.Exists(list)) throw new InvalidOperationException("Steam wurde auf diesem PC nicht gefunden.");
        foreach (var library in Libraries(File.ReadAllText(list)))
            if (File.Exists(Path.Combine(library, "steamapps", "appmanifest_" + AppId + ".acf"))) return Path.Combine(library, @"steamapps\common\SurrounDead");
        throw new InvalidOperationException("SurrounDead wurde in Steam nicht gefunden. Bitte zuerst dort installieren.");
    }
    public static IEnumerable<string> Libraries(string vdf) { return Regex.Matches(vdf, "\"path\"\\s+\"(.+?)\"").Cast<Match>().Select(m => m.Groups[1].Value.Replace(@"\\", @"\")); }

    void WaitForGame()
    {
        Func<bool> running = () => Process.GetProcessesByName("SurrounDead-Win64-Shipping").Length + Process.GetProcessesByName("KoopTunnel").Length > 0;
        if (!running()) return;
        say("Bitte SurrounDead schließen, dann geht es weiter ...");
        while (running()) Thread.Sleep(500);
    }

    public void Install()
    {
        WaitForGame();
        if (!File.Exists(marker))
        {
            if (File.Exists(Path.Combine(win64, "dwmapi.dll")) || Directory.Exists(loader)) throw new InvalidOperationException("Im Spiel steckt schon ein anderer Mod-Lader (UE4SS), zum Beispiel von SurrounSync. Bitte diesen Mod zuerst entfernen.");
            InstallLoader();
        }
        say("Koop wird eingerichtet ...");
        if (Installed) Directory.Delete(koop, true);
        Directory.CreateDirectory(koop);
        using (var data = Assembly.GetExecutingAssembly().GetManifestResourceStream("koop.zip"))
        using (var zip = new ZipArchive(data)) zip.ExtractToDirectory(koop);
        using (var check = Process.Start(new ProcessStartInfo(Path.Combine(koop, "KoopTunnel.exe"), "selftest") { UseShellExecute = false }))
        {
            check.WaitForExit();
            if (check.ExitCode != 0) throw new InvalidOperationException("Das Verbindungsprogramm startet auf diesem PC nicht richtig.");
        }
        File.WriteAllText(Path.Combine(koop, "enabled.txt"), ""); // erst jetzt lädt der Mod-Lader Koop
    }

    void InstallLoader()
    {
        say("Der Mod-Lader UE4SS wird geladen (9 MB) ...");
        string file = Path.GetTempFileName();
        try
        {
            ServicePointManager.SecurityProtocol = SecurityProtocolType.Tls12;
            try { using (var web = new WebClient()) web.DownloadFile(LoaderUrl, file); }
            catch (WebException) { throw new InvalidOperationException("Der Mod-Lader konnte nicht geladen werden. Bitte Internetverbindung prüfen und noch einmal versuchen."); }
            using (var sha = SHA256.Create()) using (var s = File.OpenRead(file))
                if (BitConverter.ToString(sha.ComputeHash(s)).Replace("-", "").ToLowerInvariant() != LoaderHash) throw new InvalidOperationException("Die geladene Datei ist nicht die erwartete. Bitte noch einmal versuchen.");
            try
            {
                ZipFile.ExtractToDirectory(file, win64);
                File.WriteAllLines(marker, new DirectoryInfo(mods).GetFileSystemInfos().Select(f => f.Name));
            }
            catch { RemoveLoader(); throw; } // vorher war beides nicht da, siehe Install
        }
        finally { File.Delete(file); }
    }
    void RemoveLoader()
    {
        File.Delete(Path.Combine(win64, "dwmapi.dll"));
        if (Directory.Exists(loader)) Directory.Delete(loader, true);
    }

    // Gibt die Namen anderer Mods zurück, wegen denen der Mod-Lader bleibt.
    public string[] Uninstall()
    {
        WaitForGame();
        say("Koop wird entfernt ...");
        if (Installed) Directory.Delete(koop, true);
        if (!File.Exists(marker)) return new string[0];
        var known = File.ReadAllLines(marker);
        var others = Directory.Exists(mods) ? new DirectoryInfo(mods).GetFileSystemInfos().Select(f => f.Name).Except(known, StringComparer.OrdinalIgnoreCase).ToArray() : new string[0];
        if (others.Length == 0) RemoveLoader();
        return others;
    }
}
