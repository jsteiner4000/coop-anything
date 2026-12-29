param([int]$Id,[int]$Ms=120)
# attack.ps1: linke Maustaste im Testfenster, ohne die Maus zu bewegen
Add-Type 'using System;using System.Runtime.InteropServices;public class A{[DllImport("user32.dll")]public static extern void mouse_event(uint f,int x,int y,uint d,IntPtr e);[DllImport("user32.dll")]public static extern IntPtr GetForegroundWindow();}'
if ([A]::GetForegroundWindow() -ne (Get-Process -Id $Id).MainWindowHandle) { 'Testfenster nicht vorn'; exit 1 }
[A]::mouse_event(2,0,0,0,[IntPtr]::Zero); Start-Sleep -Milliseconds $Ms; [A]::mouse_event(4,0,0,0,[IntPtr]::Zero)
