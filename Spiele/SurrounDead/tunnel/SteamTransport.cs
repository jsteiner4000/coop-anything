using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;

class SteamTransport : ITransport, ILobby, IDisposable
{
    const string Dll = "steam_api64";
    const CallingConvention C = CallingConvention.Cdecl;
    const int Channel = 0, Immediate = 4, Unreliable = 0, NoNagle = 1, SessionRequest = 1251, IdentitySize = 136;

    [DllImport("kernel32", CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr LoadLibrary(string path);
    [DllImport(Dll, CallingConvention = C)] [return: MarshalAs(UnmanagedType.I1)] static extern bool SteamAPI_IsSteamRunning();
    [DllImport(Dll, CallingConvention = C)] [return: MarshalAs(UnmanagedType.I1)] static extern bool SteamAPI_InitSafe();
    [DllImport(Dll, CallingConvention = C)] static extern void SteamAPI_Shutdown();
    [DllImport(Dll, CallingConvention = C)] static extern int SteamAPI_GetHSteamPipe();
    [DllImport(Dll, CallingConvention = C)] static extern void SteamAPI_ManualDispatch_Init();
    [DllImport(Dll, CallingConvention = C)] static extern void SteamAPI_ManualDispatch_RunFrame(int pipe);
    [DllImport(Dll, CallingConvention = C)] [return: MarshalAs(UnmanagedType.I1)] static extern bool SteamAPI_ManualDispatch_GetNextCallback(int pipe, out Callback msg);
    [DllImport(Dll, CallingConvention = C)] static extern void SteamAPI_ManualDispatch_FreeLastCallback(int pipe);
    [DllImport(Dll, CallingConvention = C)] static extern IntPtr SteamAPI_SteamUser_v021();
    [DllImport(Dll, CallingConvention = C)] static extern ulong SteamAPI_ISteamUser_GetSteamID(IntPtr self);
    [DllImport(Dll, CallingConvention = C)] static extern IntPtr SteamAPI_SteamFriends_v017();
    [DllImport(Dll, CallingConvention = C)] static extern IntPtr SteamAPI_SteamNetworkingMessages_SteamAPI_v002();
    [DllImport(Dll, CallingConvention = C)] [return: MarshalAs(UnmanagedType.I1)] static extern bool SteamAPI_ISteamFriends_HasFriend(IntPtr self, ulong id, int flags);
    [DllImport(Dll, CallingConvention = C)] static extern int SteamAPI_ISteamFriends_GetFriendCount(IntPtr self, int flags);
    [DllImport(Dll, CallingConvention = C)] static extern ulong SteamAPI_ISteamFriends_GetFriendByIndex(IntPtr self, int i, int flags);
    [DllImport(Dll, CallingConvention = C)] static extern IntPtr SteamAPI_ISteamFriends_GetFriendPersonaName(IntPtr self, ulong id);
    [DllImport(Dll, CallingConvention = C)] static extern IntPtr SteamAPI_ISteamFriends_GetPersonaName(IntPtr self);
    [DllImport(Dll, CallingConvention = C)] [return: MarshalAs(UnmanagedType.I1)] static extern bool SteamAPI_ISteamFriends_SetRichPresence(IntPtr self, [MarshalAs(UnmanagedType.LPStr)] string key, [MarshalAs(UnmanagedType.LPStr)] string value);
    [DllImport(Dll, CallingConvention = C)] static extern IntPtr SteamAPI_ISteamFriends_GetFriendRichPresence(IntPtr self, ulong id, [MarshalAs(UnmanagedType.LPStr)] string key);
    [DllImport(Dll, CallingConvention = C)] static extern void SteamAPI_ISteamFriends_RequestFriendRichPresence(IntPtr self, ulong id);
    [DllImport(Dll, CallingConvention = C)] [return: MarshalAs(UnmanagedType.I1)] static extern bool SteamAPI_ISteamFriends_GetFriendGamePlayed(IntPtr self, ulong id, out GameInfo info);
    [DllImport(Dll, CallingConvention = C)] static extern int SteamAPI_ISteamNetworkingMessages_SendMessageToUser(IntPtr self, byte[] identity, byte[] data, uint size, int flags, int channel);
    [DllImport(Dll, CallingConvention = C)] static extern int SteamAPI_ISteamNetworkingMessages_ReceiveMessagesOnChannel(IntPtr self, int channel, IntPtr[] messages, int max);
    [DllImport(Dll, CallingConvention = C)] [return: MarshalAs(UnmanagedType.I1)] static extern bool SteamAPI_ISteamNetworkingMessages_AcceptSessionWithUser(IntPtr self, byte[] identity);
    [DllImport(Dll, CallingConvention = C)] [return: MarshalAs(UnmanagedType.I1)] static extern bool SteamAPI_ISteamNetworkingMessages_CloseSessionWithUser(IntPtr self, byte[] identity);
    [DllImport(Dll, CallingConvention = C)] static extern void SteamAPI_SteamNetworkingIdentity_SetSteamID64(byte[] identity, ulong id);
    [DllImport(Dll, CallingConvention = C)] static extern ulong SteamAPI_SteamNetworkingIdentity_GetSteamID64(IntPtr identity);
    [DllImport(Dll, CallingConvention = C)] static extern void SteamAPI_SteamNetworkingMessage_t_Release(IntPtr message);

    [StructLayout(LayoutKind.Sequential, Pack = 8)] struct Callback { public int User; public int Id; public IntPtr Param; public int Size; }
    [StructLayout(LayoutKind.Sequential, Pack = 8)] struct GameInfo { public ulong Game; public uint Ip; public ushort Port; public ushort Query; public ulong Lobby; }

    readonly IntPtr friends, messages;
    readonly int pipe;
    readonly Func<ulong, bool> allowed;
    readonly Dictionary<ulong, byte[]> identities = new Dictionary<ulong, byte[]>();
    readonly IntPtr[] one = new IntPtr[1];

    public SteamTransport(string dll, Func<ulong, bool> allow)
    {
        if (!File.Exists(dll)) throw new InvalidOperationException("steam_api64.dll is missing: " + dll);
        if (LoadLibrary(dll) == IntPtr.Zero) throw new Win32Exception();
        Environment.SetEnvironmentVariable("SteamAppId", "1645820");
        Environment.SetEnvironmentVariable("SteamGameId", "1645820");
        if (!SteamAPI_IsSteamRunning()) throw new InvalidOperationException("Steam is not running. Start Steam, then restart the game.");
        if (!SteamAPI_InitSafe()) throw new InvalidOperationException("Could not connect to Steam. Are you signed in with the account that owns SurrounDead?");
        SteamAPI_ManualDispatch_Init();
        pipe = SteamAPI_GetHSteamPipe();
        friends = SteamAPI_SteamFriends_v017();
        messages = SteamAPI_SteamNetworkingMessages_SteamAPI_v002();
        if (friends == IntPtr.Zero || messages == IntPtr.Zero) throw new InvalidOperationException("This version of Steam is not supported.");
        allowed = allow;
    }

    public bool IsFriend(ulong id) { return SteamAPI_ISteamFriends_HasFriend(friends, id, Immediate); }
    public bool IsAllowed(ulong peer) { return allowed(peer); }

    public ulong Id { get { return SteamAPI_ISteamUser_GetSteamID(SteamAPI_SteamUser_v021()); } }
    public string Me { get { return Utf8(SteamAPI_ISteamFriends_GetPersonaName(friends)); } }
    public void Announce(bool hosting) { SteamAPI_ISteamFriends_SetRichPresence(friends, "koop", hosting ? "host" : ""); }

    public IEnumerable<Friend> Friends()
    {
        for (int i = 0, n = SteamAPI_ISteamFriends_GetFriendCount(friends, Immediate); i < n; i++)
        {
            ulong id = SteamAPI_ISteamFriends_GetFriendByIndex(friends, i, Immediate); GameInfo g;
            if (SteamAPI_ISteamFriends_GetFriendGamePlayed(friends, id, out g) && (g.Game & 0xFFFFFF) == 1645820)
            {
                bool hosting = Utf8(SteamAPI_ISteamFriends_GetFriendRichPresence(friends, id, "koop")) == "host";
                SteamAPI_ISteamFriends_RequestFriendRichPresence(friends, id);
                yield return new Friend { Id = id, Hosting = hosting, Name = Utf8(SteamAPI_ISteamFriends_GetFriendPersonaName(friends, id)) };
            }
        }
    }
    static string Utf8(IntPtr p) { int n = 0; while (Marshal.ReadByte(p, n) != 0) n++; var b = new byte[n]; Marshal.Copy(p, b, 0, n); return Encoding.UTF8.GetString(b); }

    byte[] Identity(ulong id)
    {
        byte[] b;
        if (!identities.TryGetValue(id, out b)) { identities[id] = b = new byte[IdentitySize]; SteamAPI_SteamNetworkingIdentity_SetSteamID64(b, id); }
        return b;
    }

    // Einmal pro Durchlauf: Sitzungsanfragen beantworten, Fremde bleiben unbeantwortet.
    public void Dispatch()
    {
        Callback m;
        SteamAPI_ManualDispatch_RunFrame(pipe);
        while (SteamAPI_ManualDispatch_GetNextCallback(pipe, out m))
        {
            if (m.Id == SessionRequest)
            {
                ulong id = SteamAPI_SteamNetworkingIdentity_GetSteamID64(m.Param);
                if (IsAllowed(id)) SteamAPI_ISteamNetworkingMessages_AcceptSessionWithUser(messages, Identity(id));
            }
            SteamAPI_ManualDispatch_FreeLastCallback(pipe);
        }
    }

    public bool Receive(out ulong peer, out byte[] data)
    {
        peer = 0; data = null;
        if (SteamAPI_ISteamNetworkingMessages_ReceiveMessagesOnChannel(messages, Channel, one, 1) < 1) return false;
        // SteamNetworkingMessage_t (x64): Daten bei 0, Größe bei 8, Absender bei 16
        data = new byte[Marshal.ReadInt32(one[0], 8)];
        Marshal.Copy(Marshal.ReadIntPtr(one[0]), data, 0, data.Length);
        peer = SteamAPI_SteamNetworkingIdentity_GetSteamID64(one[0] + 16);
        SteamAPI_SteamNetworkingMessage_t_Release(one[0]);
        return true;
    }
    public void Send(ulong peer, byte[] data) { SteamAPI_ISteamNetworkingMessages_SendMessageToUser(messages, Identity(peer), data, (uint)data.Length, Unreliable | NoNagle, Channel); }
    public void Close(ulong peer) { SteamAPI_ISteamNetworkingMessages_CloseSessionWithUser(messages, Identity(peer)); }
    public void Dispose() { SteamAPI_Shutdown(); }
}
