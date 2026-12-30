using System;
using System.IO;
using System.Linq;

static class Backup
{
    const int Keep = 10;

    public static void Run(string saved, string target)
    {
        if (!Directory.Exists(saved)) return;
        Copy(saved, Path.Combine(target, DateTime.Now.ToString("yyyy-MM-dd_HH-mm-ss")));
        foreach (var old in Directory.GetDirectories(target, "????-??-??_??-??-??").OrderByDescending(d => d, StringComparer.Ordinal).Skip(Keep)) Directory.Delete(old, true);
    }

    // Bis Testversion 7 lag hier der Stand der Gäste. Das Spiel zeigt den Ordner als Welt an. Erst nach Run aufrufen, dann ist er gesichert.
    public static void RemoveFakeWorld(string saved)
    {
        string fake = Path.Combine(saved, "SaveGames", "KoopGast");
        if (Directory.Exists(fake) && !File.Exists(Path.Combine(fake, "Slot.sav"))) Directory.Delete(fake, true);
    }

    static void Copy(string from, string to)
    {
        Directory.CreateDirectory(to);
        foreach (var f in Directory.GetFiles(from)) File.Copy(f, Path.Combine(to, Path.GetFileName(f)), true);
        foreach (var d in Directory.GetDirectories(from)) Copy(d, Path.Combine(to, Path.GetFileName(d)));
    }
}
