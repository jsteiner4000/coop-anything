param([int]$Id)
Add-Type 'using System;using System.Runtime.InteropServices;public class F{[DllImport("user32.dll")]public static extern bool SetForegroundWindow(IntPtr h);[DllImport("user32.dll")]public static extern void keybd_event(byte k,byte s,uint f,IntPtr e);[DllImport("user32.dll")]public static extern IntPtr GetForegroundWindow();}'
$h=(Get-Process -Id $Id).MainWindowHandle
[F]::keybd_event(0x12,0,0,[IntPtr]::Zero); $r=[F]::SetForegroundWindow($h); [F]::keybd_event(0x12,0,2,[IntPtr]::Zero); Start-Sleep -Milliseconds 400
"vorn: $([F]::GetForegroundWindow() -eq $h)"
