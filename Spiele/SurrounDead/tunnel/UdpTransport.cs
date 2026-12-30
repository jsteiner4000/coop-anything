using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Net;
using System.Net.Sockets;

// Testersatz ohne Steam: Kennung = lokaler Port der Gegenseite.
class UdpTransport : ITransport, ILobby
{
    readonly Socket socket;
    readonly byte[] buffer = new byte[65536];
    // KOOP_LAG=40,15: 40 ms Verzögerung je Richtung, dazu bis zu 15 ms Schwankung, wie im Internet
    readonly int lag, sway;
    readonly Random random = new Random(1);
    readonly Stopwatch watch = Stopwatch.StartNew();
    readonly Queue<KeyValuePair<double, KeyValuePair<ulong, byte[]>>> late = new Queue<KeyValuePair<double, KeyValuePair<ulong, byte[]>>>();
    public UdpTransport(int port)
    {
        socket = Loopback.Open(port);
        var p = (Environment.GetEnvironmentVariable("KOOP_LAG") ?? "0,0").Split(',');
        lag = int.Parse(p[0]); sway = int.Parse(p[1]);
    }
    public bool Receive(out ulong peer, out byte[] data)
    {
        while (late.Count > 0 && late.Peek().Key <= watch.Elapsed.TotalMilliseconds) { var m = late.Dequeue().Value; Loopback.Write(socket, m.Value, new IPEndPoint(IPAddress.Loopback, (int)m.Key)); }
        EndPoint from;
        data = Loopback.Read(socket, buffer, out from);
        peer = data == null ? 0 : (ulong)((IPEndPoint)from).Port;
        return data != null;
    }
    public void Send(ulong peer, byte[] data)
    {
        if (lag > 0) { late.Enqueue(new KeyValuePair<double, KeyValuePair<ulong, byte[]>>(watch.Elapsed.TotalMilliseconds + lag + random.Next(sway), new KeyValuePair<ulong, byte[]>(peer, (byte[])data.Clone()))); return; }
        Loopback.Write(socket, data, new IPEndPoint(IPAddress.Loopback, (int)peer));
    }
    public bool IsAllowed(ulong peer) { return true; }
    public void Close(ulong peer) { }
    public ulong Id { get { return (ulong)((IPEndPoint)socket.LocalEndPoint).Port; } }
    public string Me { get { return "Spieler " + ((IPEndPoint)socket.LocalEndPoint).Port; } }
    public bool IsFriend(ulong id) { return true; }
    public void Announce(bool hosting) { }
    public IEnumerable<Friend> Friends() { yield return new Friend { Id = 9000, Hosting = true, Name = "Mika" }; yield return new Friend { Id = 9100, Name = "Jonas" }; }
}
