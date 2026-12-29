# mouse.ps1: echter Mausklick ins Spielfenster, nur wenn es vorn ist (X, Y in Bildschirmpunkten)
param([int]$Id, [int]$X, [int]$Y)
Add-Type 'using System;using System.Runtime.InteropServices;public class M{[DllImport("user32.dll")]public static extern bool SetProcessDPIAware();[DllImport("user32.dll")]public static extern bool SetCursorPos(int x,int y);[DllImport("user32.dll")]public static extern void mouse_event(uint f,int x,int y,uint d,IntPtr e);[DllImport("user32.dll")]public static extern IntPtr GetForegroundWindow();}'
[void][M]::SetProcessDPIAware()
if ([M]::GetForegroundWindow() -ne (Get-Process -Id $Id).MainWindowHandle) { 'Spiel nicht vorn'; exit 1 }
[void][M]::SetCursorPos($X, $Y); [M]::mouse_event(1, 2, 2, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 300
[M]::mouse_event(2, 0, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 80; [M]::mouse_event(4, 0, 0, 0, [IntPtr]::Zero)
