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

    static void Copy(string from, string to)
    {
        Directory.CreateDirectory(to);
        foreach (var f in Directory.GetFiles(from)) File.Copy(f, Path.Combine(to, Path.GetFileName(f)), true);
        foreach (var d in Directory.GetDirectories(from)) Copy(d, Path.Combine(to, Path.GetFileName(d)));
    }
}
