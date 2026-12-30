using System.Linq;
using System.IO;
using System;
using System.Collections.Generic;
using System.Net;
using System.Net.Sockets;
using System.Threading;

static class SelfTest
{
    // Verbindet Gäste und Host im Speicher. Kennung = Nummer des Gastes, 99 = Host.
    class Wire
    {
        public readonly Dictionary<ulong, Queue<KeyValuePair<ulong, byte[]>>> Inbox = new Dictionary<ulong, Queue<KeyValuePair<ulong, byte[]>>>();
        public ITransport End(ulong id, params ulong[] allowed) { Inbox[id] = new Queue<KeyValuePair<ulong, byte[]>>(); return new WireEnd { W = this, Id = id, Allowed = new HashSet<ulong>(allowed) }; }
    }
    class WireEnd : ITransport
    {
        public Wire W; public ulong Id; public HashSet<ulong> Allowed;
        public bool Receive(out ulong peer, out byte[] data)
        {
            peer = 0; data = null; if (W.Inbox[Id].Count == 0) return false;
            var m = W.Inbox[Id].Dequeue(); peer = m.Key; data = m.Value; return true;
        }
        public void Send(ulong peer, byte[] data) { W.Inbox[peer].Enqueue(new KeyValuePair<ulong, byte[]>(Id, data)); }
        public bool IsAllowed(ulong peer) { return Allowed.Contains(peer); }
        public void Close(ulong peer) { }
    }

    static UdpClient Local() { return new UdpClient(new IPEndPoint(IPAddress.Loopback, 0)); }
    static int Port(UdpClient c) { return ((IPEndPoint)c.Client.LocalEndPoint).Port; }
    static byte[] Take(UdpClient c, Action pump, ref IPEndPoint from)
    {
        for (int i = 0; i < 200; i++) { pump(); if (c.Available > 0) return c.Receive(ref from); Thread.Sleep(1); }
        return null;
    }
    static bool Same(byte[] a, byte[] b)
    {
        if (a == null || a.Length != b.Length) return false;
        for (int i = 0; i < a.Length; i++) if (a[i] != b[i]) return false;
        return true;
    }

    static bool BothDirections()
    {
        var w = new Wire(); var server = Local(); var game = Local(); var rnd = new Random(1);
        using (var host = new HostTunnel(w.End(99, 1), Port(server))) using (var guest = new GuestTunnel(w.End(1, 99), 99, 0))
        {
            Action pump = () => { guest.Pump(); host.Pump(); guest.Pump(); }; IPEndPoint from = null, x = null;
            for (int i = 0; i < 1000; i++)
            {
                var a = new byte[1 + rnd.Next(1200)]; rnd.NextBytes(a); var b = new byte[1 + rnd.Next(1200)]; rnd.NextBytes(b);
                game.Send(a, a.Length, new IPEndPoint(IPAddress.Loopback, guest.Port));
                if (!Same(Take(server, pump, ref from), a)) return false;
                server.Send(b, b.Length, from);
                if (!Same(Take(game, pump, ref x), b)) return false;
            }
            return true;
        }
    }

    static bool TwoFriends()
    {
        var w = new Wire(); var server = Local(); var g1 = Local(); var g2 = Local();
        using (var host = new HostTunnel(w.End(99, 1, 2), Port(server))) using (var t1 = new GuestTunnel(w.End(1, 99), 99, 0)) using (var t2 = new GuestTunnel(w.End(2, 99), 99, 0))
        {
            Action pump = () => { t1.Pump(); t2.Pump(); host.Pump(); t1.Pump(); t2.Pump(); }; IPEndPoint a = null, b = null, x = null;
            g1.Send(new byte[] { 1 }, 1, new IPEndPoint(IPAddress.Loopback, t1.Port)); if (Take(server, pump, ref a) == null) return false;
            g2.Send(new byte[] { 2 }, 1, new IPEndPoint(IPAddress.Loopback, t2.Port)); if (Take(server, pump, ref b) == null) return false;
            if (a.Port == b.Port || host.Sessions != 2) return false;
            server.Send(new byte[] { 22 }, 1, b); server.Send(new byte[] { 11 }, 1, a);
            return Same(Take(g1, pump, ref x), new byte[] { 11 }) && Same(Take(g2, pump, ref x), new byte[] { 22 }) && g1.Available == 0 && g2.Available == 0;
        }
    }

    static bool Stranger()
    {
        var w = new Wire(); var server = Local(); var hostEnd = w.End(99, 1); var stranger = w.End(666, 99);
        using (var host = new HostTunnel(hostEnd, Port(server)))
        {
            stranger.Send(99, new byte[] { 1 }); host.Pump(); Thread.Sleep(20);
            return host.Sessions == 0 && server.Available == 0;
        }
    }

    static bool IdleSession()
    {
        long now = 0; var w = new Wire(); var server = Local(); var hostEnd = w.End(99, 1); var friend = w.End(1, 99);
        using (var host = new HostTunnel(hostEnd, Port(server), () => now))
        {
            friend.Send(99, new byte[] { 1 }); host.Pump(); if (host.Sessions != 1) return false;
            now = 89000; host.Pump(); if (host.Sessions != 1) return false;
            now = 90001; host.Pump(); return host.Sessions == 0;
        }
    }

    class FakeLobby : ILobby
    {
        public bool Hosting;
        public string Me { get { return "Ich"; } }
        public ulong Id { get { return 99; } }
        public bool IsFriend(ulong id) { return id == 1; }
        public void Announce(bool hosting) { Hosting = hosting; }
        public IEnumerable<Friend> Friends() { yield return new Friend { Id = 1, Hosting = true, Name = "Mi\tka\n" }; }
    }

    static bool Commands()
    {
        var w = new Wire(); var lobby = new FakeLobby(); var end = w.End(99); var friend = w.End(1, 99); var server = Local();
        using (var s = new Service(end, lobby, Port(server), 0))
        {
            if (s.Status != "idle" || s.Allows(1)) return false;
            friend.Send(99, new byte[] { 1 }); s.Pump(); if (w.Inbox[99].Count != 0) return false;
            s.Command("host"); if (s.Status != "waiting" || !lobby.Hosting || !s.Allows(1) || s.Allows(666)) return false;
            s.Command("join 666"); if (!s.Status.StartsWith("error") || lobby.Hosting || s.Allows(666)) return false;
            s.Command("join quatsch"); if (!s.Status.StartsWith("error")) return false;
            s.Command("join 1"); if (s.Status != "waiting" || !s.Allows(1) || s.Allows(2)) return false;
            s.Command("host"); s.Command("host"); s.Command("stop"); if (s.Status != "idle" || lobby.Hosting) return false;
            return s.Report() == "idle\nIch\t99\n1\t1\tMi ka \n";
        }
    }

    static bool StartOption()
    {
        return Program.Arguments("\"E:\\Sp iele\\a.exe\" SurrounDead -dx11 ") == "SurrounDead -dx11" && Program.Arguments("a.exe -vulkan") == "-vulkan" && Program.Arguments("\"a.exe\"") == "" && Program.Arguments("a.exe") == "" && Program.Arguments(null) == "";
    }

    static bool SaveBackup()
    {
        string root = Path.Combine(Path.GetTempPath(), "koop-" + Guid.NewGuid().ToString("N")), saved = Path.Combine(root, "Saved"), target = Path.Combine(root, "Sicherungen");
        try
        {
            Backup.Run(saved, target); if (Directory.Exists(target)) return false;
            Directory.CreateDirectory(Path.Combine(saved, "SaveGames")); File.WriteAllText(Path.Combine(saved, "SaveGames", "welt.sav"), "x");
            for (int i = 10; i < 21; i++) Directory.CreateDirectory(Path.Combine(target, "2020-01-" + i + "_00-00-00"));
            Directory.CreateDirectory(Path.Combine(target, "von mir"));
            Backup.Run(saved, target);
            var left = Directory.GetDirectories(target).Select(Path.GetFileName).OrderBy(n => n, StringComparer.Ordinal).ToArray();
            string games = Path.Combine(saved, "SaveGames"), fake = Path.Combine(games, "KoopGast");
            Backup.RemoveFakeWorld(saved);
            Directory.CreateDirectory(fake); File.WriteAllText(Path.Combine(fake, "1.sav"), "x");
            Backup.RemoveFakeWorld(saved); if (Directory.Exists(fake) || !File.Exists(Path.Combine(games, "welt.sav"))) return false;
            Directory.CreateDirectory(fake); File.WriteAllText(Path.Combine(fake, "Slot.sav"), "x");
            Backup.RemoveFakeWorld(saved); if (!Directory.Exists(fake)) return false;
            return left.Length == 11 && left[0] == "2020-01-12_00-00-00" && left[10] == "von mir" && File.ReadAllText(Path.Combine(target, left[9], "SaveGames", "welt.sav")) == "x";
        }
        finally { Directory.Delete(root, true); }
    }

    public static int Run()
    {
        var tests = new Dictionary<string, Func<bool>> { { "beide Richtungen", BothDirections }, { "zwei Freunde", TwoFriends }, { "Fremder", Stranger }, { "Ruhezeit", IdleSession }, { "Befehle", Commands }, { "Startvariante", StartOption }, { "Sicherungen", SaveBackup } };
        int ok = 0;
        foreach (var t in tests)
        {
            bool r; try { r = t.Value(); } catch (Exception e) { Console.WriteLine(e.Message); r = false; }
            Console.WriteLine((r ? "OK      " : "FEHLER  ") + t.Key); if (r) ok++;
        }
        Console.WriteLine(ok + "/" + tests.Count + " OK");
        return ok == tests.Count ? 0 : 1;
    }
}
