using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;

// Liest die Logik von Blueprint-Funktionen (Kismet-Bytecode) aus einem laufenden Unreal-5-Spiel. Nur lesend.
// Aufruf: Kismet <Prozessnummer> <Liste "Adresse|Name"> <Ausgabe>. Namen erscheinen als {Nummer}, Lua löst sie danach auf (siehe read.sh).
class Kismet
{
    [DllImport("kernel32.dll")] static extern IntPtr OpenProcess(int access, bool inherit, int pid);
    [DllImport("kernel32.dll")] static extern bool ReadProcessMemory(IntPtr p, IntPtr at, byte[] buf, IntPtr n, out IntPtr read);
    const int SCRIPT = 0x60, OBJECT_NAME = 0x18, FIELD_NAME = 0x20; // UE 5.6: UStruct::Script, UObject::Name, FField::Name
    static IntPtr proc; static byte[] c; static int i; static StringBuilder o;

    static byte[] Mem(long at, int n) { var b = new byte[n]; IntPtr r; return ReadProcessMemory(proc, (IntPtr)at, b, (IntPtr)n, out r) && (int)r == n ? b : null; }
    static string NameAt(long at) { var b = Mem(at, 8); return b == null ? "?" : N(BitConverter.ToUInt32(b, 0), BitConverter.ToInt32(b, 4)); }
    static string N(uint index, int number) { return "{" + index + "}" + (number > 0 ? "_" + (number - 1) : ""); }
    static byte B() { return c[i++]; }
    static uint U() { i += 4; return BitConverter.ToUInt32(c, i - 4); }
    static long Q() { i += 8; return BitConverter.ToInt64(c, i - 8); }
    static string D(int n) { var s = new string[n]; for (int k = 0; k < n; k++) s[k] = BitConverter.Int64BitsToDouble(Q()).ToString("0.####", CultureInfo.InvariantCulture); return string.Join(",", s); }
    static string Name() { uint a = U(); U(); return N(a, (int)U()); }
    static string Obj() { long p = Q(); return p == 0 ? "null" : NameAt(p + OBJECT_NAME); }
    static string Prop() { long p = Q(); return p == 0 ? "null" : NameAt(p + FIELD_NAME); }
    static string List(byte end, string sep) { var s = new List<string>(); while (c[i] != end) s.Add(E()); i++; return string.Join(sep, s); }

    static string E()
    {
        byte t = B(); string a, b;
        switch (t)
        {
            case 0x00: case 0x01: case 0x02: case 0x48: case 0x6C: return Prop();
            case 0x04: return "return " + E();
            case 0x06: return "goto " + U();
            case 0x07: a = U().ToString(); return "if not (" + E() + ") goto " + a;
            case 0x0B: return "";
            case 0x0C: return U().ToString();
            case 0x0F: Q(); a = E(); return a + " = " + E();
            case 0x11: a = Prop(); return a + ":" + B();
            case 0x12: case 0x19: case 0x1A: a = E(); U(); Q(); return a + "." + E();
            case 0x13: case 0x2E: case 0x52: case 0x54: case 0x55: a = Obj(); return "cast<" + a + ">(" + E() + ")";
            case 0x14: case 0x43: case 0x44: case 0x5F: case 0x60: a = E(); return a + " = " + E();
            case 0x17: return "self";
            case 0x18: U(); return E();
            case 0x1B: case 0x45: a = Name(); return a + "(" + List(0x16, ", ") + ")";
            case 0x1C: case 0x46: case 0x68: a = Obj(); return a + "(" + List(0x16, ", ") + ")";
            case 0x63: a = Obj(); return "broadcast " + a + "(" + List(0x16, ", ") + ")";
            case 0x1D: return ((int)U()).ToString();
            case 0x1E: i += 4; return BitConverter.ToSingle(c, i - 4).ToString("0.####", CultureInfo.InvariantCulture);
            case 0x1F: { int s = i; while (c[i] != 0) i++; return "\"" + Encoding.ASCII.GetString(c, s, i++ - s) + "\""; }
            case 0x34: { int s = i; while (c[i] != 0 || c[i + 1] != 0) i += 2; i += 2; return "\"" + Encoding.Unicode.GetString(c, s, i - 2 - s) + "\""; }
            case 0x20: return Obj();
            case 0x21: return "'" + Name() + "'";
            case 0x22: return "Rot(" + D(3) + ")";
            case 0x23: return "Vec(" + D(3) + ")";
            case 0x2B: return "Transform(" + D(10) + ")";
            case 0x24: case 0x2C: return B().ToString();
            case 0x25: return "0"; case 0x26: return "1"; case 0x27: return "true"; case 0x28: return "false";
            case 0x29: switch (B()) { case 0: return "\"\""; case 1: a = E(); E(); E(); return "T" + a; case 4: Q(); E(); return "T" + E(); default: return "T" + E(); }
            case 0x2A: case 0x2D: return "none";
            case 0x2F: a = Obj(); U(); return a + "{" + List(0x30, ", ") + "}";
            case 0x31: a = E(); return a + " = [" + List(0x32, ", ") + "]";
            case 0x33: return "&" + Prop();
            case 0x35: case 0x36: return Q().ToString();
            case 0x37: return D(1);
            case 0x38: B(); return E();
            case 0x39: a = E(); U(); return a + " = set[" + List(0x3A, ", ") + "]";
            case 0x3B: a = E(); U(); return a + " = map[" + List(0x3C, ", ") + "]";
            case 0x3D: Q(); U(); return "set[" + List(0x3E, ", ") + "]";
            case 0x3F: Q(); Q(); U(); return "map[" + List(0x40, ", ") + "]";
            case 0x65: Q(); U(); return "[" + List(0x66, ", ") + "]";
            case 0x41: i += 12; return "Vec3f";
            case 0x42: a = Prop(); return E() + "." + a;
            case 0x4B: return "delegate " + Name();
            case 0x4C: return "push " + U();
            case 0x4D: return "pop";
            case 0x4E: return "goto (" + E() + ")";
            case 0x4F: return "if not (" + E() + ") pop";
            case 0x50: case 0x5A: case 0x5E: case 0x4A: return "";
            case 0x51: case 0x67: case 0x6D: return E();
            case 0x5B: return U().ToString();
            case 0x5C: a = E(); return a + " += " + E();
            case 0x5D: return "clear " + E();
            case 0x61: a = Name(); b = E(); return b + " = bind " + a + " on " + E();
            case 0x62: a = E(); return a + " -= " + E();
            case 0x64: a = Prop(); return "frame." + a + " = " + E();
            case 0x69:
                { i += 2; int n = BitConverter.ToUInt16(c, i - 2); U(); var s = "switch(" + E() + "){"; for (int k = 0; k < n; k++) { s += E() + ": "; U(); s += E() + "; "; } return s + "else " + E() + "}"; }
            case 0x6B: a = E(); return a + "[" + E() + "]";
            default: throw new Exception("unbekannt 0x" + t.ToString("X2") + " bei " + (i - 1));
        }
    }

    static int Main(string[] a)
    {
        proc = OpenProcess(0x10, false, int.Parse(a[0])); o = new StringBuilder();
        foreach (var line in File.ReadAllLines(a[1]))
        {
            var p = line.Split('|'); if (p.Length < 2) continue;
            var h = Mem(long.Parse(p[0]) + SCRIPT, 12); int n = h == null ? 0 : BitConverter.ToInt32(h, 8);
            o.Append("\n### ").Append(p[1]).Append(" (").Append(n).Append(")\n");
            if (n <= 0 || n > 4000000) continue;
            c = Mem(BitConverter.ToInt64(h, 0), n); i = 0; if (c == null) continue;
            try { while (i < n && c[i] != 0x53) { int s = i; var e = E(); if (e != "") o.Append(s).Append(": ").Append(e).Append('\n'); } }
            catch (Exception e) { o.Append("ABBRUCH ").Append(e.Message).Append('\n'); }
        }
        File.WriteAllText(a[2], o.ToString()); return 0;
    }
}
