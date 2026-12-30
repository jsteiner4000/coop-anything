using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;

struct Friend { public ulong Id; public bool Hosting; public string Name; }
interface ILobby { string Me { get; } ulong Id { get; } bool IsFriend(ulong id); void Announce(bool hosting); IEnumerable<Friend> Friends(); }

// Führt die Befehle des Koop-Menüs aus und beschreibt den Zustand für das Menü.
class Service : IDisposable
{
    readonly ITransport transport;
    readonly ILobby lobby;
    readonly int gamePort, listenPort;
    HostTunnel host; GuestTunnel guest; ulong target; string error;

    public Service(ITransport t, ILobby l, int gamePort, int listenPort) { transport = t; lobby = l; this.gamePort = gamePort; this.listenPort = listenPort; }

    public string Status
    {
        get
        {
            if (error != null) return "error " + error;
            if (host == null && guest == null) return "idle";
            int n = host != null ? host.Sessions : guest.Connected ? 1 : 0;
            return n == 0 ? "waiting" : "connected " + n;
        }
    }

    public bool Allows(ulong id) { return host != null ? lobby.IsFriend(id) : guest != null && id == target; }

    public void Command(string text)
    {
        Stop();
        try
        {
            if (text == "host") { host = new HostTunnel(transport, gamePort); lobby.Announce(true); }
            else if (text.StartsWith("join "))
            {
                if (!ulong.TryParse(text.Substring(5), out target) || !lobby.IsFriend(target)) error = "Not a Steam friend";
                else guest = new GuestTunnel(transport, target, listenPort);
            }
        }
        catch (Exception e) { Stop(); error = e.Message; }
    }

    public void Pump()
    {
        ulong peer; byte[] data;
        if (host != null) host.Pump(); else if (guest != null) guest.Pump(); else while (transport.Receive(out peer, out data)) { }
    }

    static string Line(string s) { return new string(s.Select(c => char.IsControl(c) ? ' ' : c).ToArray()); }
    public string Report()
    {
        var b = new StringBuilder(Line(Status) + "\n" + Line(lobby.Me) + "\t" + lobby.Id + "\n");
        foreach (var f in lobby.Friends().OrderByDescending(f => f.Hosting).ThenBy(f => f.Name)) b.Append(f.Id + "\t" + (f.Hosting ? 1 : 0) + "\t" + Line(f.Name) + "\n");
        return b.ToString();
    }

    void Stop()
    {
        if (host != null) { host.Dispose(); lobby.Announce(false); }
        if (guest != null) guest.Dispose();
        host = null; guest = null; error = null;
    }
    public void Dispose() { Stop(); }
}
