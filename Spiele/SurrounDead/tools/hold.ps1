param([int]$Id,[int[]]$Keys,[int]$Ms)
Add-Type 'using System;using System.Runtime.InteropServices;public class K{[DllImport("user32.dll")]public static extern uint MapVirtualKey(uint k,uint t);[DllImport("user32.dll")]public static extern void keybd_event(byte k,byte s,uint f,IntPtr e);[DllImport("user32.dll")]public static extern IntPtr GetForegroundWindow();}'
if ([K]::GetForegroundWindow() -ne (Get-Process -Id $Id).MainWindowHandle) { 'Testfenster nicht vorn'; exit 1 }
foreach($k in $Keys){[K]::keybd_event($k,[K]::MapVirtualKey($k,0),0,[IntPtr]::Zero); Start-Sleep -Milliseconds 150}
Start-Sleep -Milliseconds $Ms
foreach($k in $Keys){[K]::keybd_event($k,[K]::MapVirtualKey($k,0),2,[IntPtr]::Zero)}
