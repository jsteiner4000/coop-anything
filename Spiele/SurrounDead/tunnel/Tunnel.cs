using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Linq;
using System.Net;
using System.Net.Sockets;

interface ITransport { bool Receive(out ulong peer, out byte[] data); void Send(ulong peer, byte[] data); bool IsAllowed(ulong peer); void Close(ulong peer); }

static class Loopback
{
    public static Socket Open(int port)
    {
        var s = new Socket(AddressFamily.InterNetwork, SocketType.Dgram, ProtocolType.Udp) { Blocking = false, ReceiveBufferSize = 1 << 20, SendBufferSize = 1 << 20 };
        // Ohne SIO_UDP_CONNRESET=false wirft Windows beim Empfang Fehler, solange das Spiel noch nicht lauscht.
        s.IOControl(-1744830452, new byte[4], null);
        s.Bind(new IPEndPoint(IPAddress.Loopback, port));
        return s;
    }
    public static byte[] Read(Socket s, byte[] buffer, out EndPoint from)
    {
        from = new IPEndPoint(IPAddress.Any, 0);
        if (s.Available == 0) return null;
        int n = s.ReceiveFrom(buffer, ref from);
        var data = new byte[n];
        Buffer.BlockCopy(buffer, 0, data, 0, n);
        return data;
    }
    public static void Write(Socket s, byte[] data, EndPoint to)
    {
        // Voller Puffer: Paket verwerfen wie bei UDP üblich, das Spiel sendet erneut.
        try { s.SendTo(data, to); } catch (SocketException e) { if (e.SocketErrorCode != SocketError.WouldBlock) throw; }
    }
}

class HostTunnel : IDisposable
{
    const long IdleMs = 90000; // länger als Unreals Zeitlimit von 60 s
    class Session { public Socket Socket; public long Last; }

    readonly ITransport transport;
    readonly IPEndPoint game;
    readonly Func<long> clock;
    readonly Dictionary<ulong, Session> sessions = new Dictionary<ulong, Session>();
    readonly byte[] buffer = new byte[65536];

    public HostTunnel(ITransport t, int gamePort, Func<long> clock = null)
    {
        transport = t;
        game = new IPEndPoint(IPAddress.Loopback, gamePort);
        var watch = Stopwatch.StartNew();
        this.clock = clock ?? (() => watch.ElapsedMilliseconds);
    }
    public int Sessions { get { return sessions.Count; } }

    public void Pump()
    {
        ulong peer; byte[] data; EndPoint from; long now = clock();
        while (transport.Receive(out peer, out data))
        {
            if (!transport.IsAllowed(peer)) continue;
            Session s;
            if (!sessions.TryGetValue(peer, out s)) sessions[peer] = s = new Session { Socket = Loopback.Open(0) };
            s.Last = now;
            Loopback.Write(s.Socket, data, game);
        }
        foreach (var e in sessions.ToArray())
        {
            while ((data = Loopback.Read(e.Value.Socket, buffer, out from)) != null)
                if (game.Equals(from)) transport.Send(e.Key, data);
            if (now - e.Value.Last <= IdleMs) continue;
            e.Value.Socket.Close();
            sessions.Remove(e.Key);
            transport.Close(e.Key);
        }
    }
    public void Dispose() { foreach (var e in sessions) { e.Value.Socket.Close(); transport.Close(e.Key); } sessions.Clear(); }
}

class GuestTunnel : IDisposable
{
    readonly ITransport transport;
    readonly ulong host;
    readonly Socket socket;
    readonly byte[] buffer = new byte[65536];
    EndPoint game;

    public GuestTunnel(ITransport t, ulong host, int listenPort) { transport = t; this.host = host; socket = Loopback.Open(listenPort); }
    public int Port { get { return ((IPEndPoint)socket.LocalEndPoint).Port; } }
    public bool Connected { get; private set; }

    public void Pump()
    {
        ulong peer; byte[] data; EndPoint from;
        while ((data = Loopback.Read(socket, buffer, out from)) != null) { game = from; transport.Send(host, data); }
        while (transport.Receive(out peer, out data))
            if (peer == host && game != null) { Connected = true; Loopback.Write(socket, data, game); }
    }
    public void Dispose() { socket.Close(); transport.Close(host); }
}
