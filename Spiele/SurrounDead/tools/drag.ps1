param([int]$Id,[int]$X,[int]$Y,[int]$X2=-1,[int]$Y2=-1,[switch]$Right)
# drag.ps1: Maus im Testfenster (Koordinaten wie im Bild von pic.sh) klicken oder ziehen
Add-Type 'using System;using System.Runtime.InteropServices;public class D{public struct R{public int L,T,Ri,B;}[DllImport("user32.dll")]public static extern bool GetWindowRect(IntPtr h,out R r);[DllImport("user32.dll")]public static extern bool SetCursorPos(int x,int y);[DllImport("user32.dll")]public static extern bool SetProcessDPIAware();[DllImport("user32.dll")]public static extern void mouse_event(uint f,int x,int y,uint d,IntPtr e);[DllImport("user32.dll")]public static extern IntPtr GetForegroundWindow();}'
[void][D]::SetProcessDPIAware(); $h=(Get-Process -Id $Id).MainWindowHandle
if ([D]::GetForegroundWindow() -ne $h) { 'Testfenster nicht vorn'; exit 1 }
$r=New-Object D+R; [void][D]::GetWindowRect($h,[ref]$r)
function Go($a,$b){ [void][D]::SetCursorPos($r.L+$a,$r.T+$b); [D]::mouse_event(1,1,0,0,[IntPtr]::Zero); Start-Sleep -Milliseconds 60 }
Go $X $Y; Start-Sleep -Milliseconds 250
if($Right){[D]::mouse_event(8,0,0,0,[IntPtr]::Zero);Start-Sleep -Milliseconds 80;[D]::mouse_event(16,0,0,0,[IntPtr]::Zero);exit}
[D]::mouse_event(2,0,0,0,[IntPtr]::Zero); Start-Sleep -Milliseconds 120
if($X2 -ge 0){ 1..12 | ForEach-Object { Go ($X+($X2-$X)*$_/12) ($Y+($Y2-$Y)*$_/12) }; Start-Sleep -Milliseconds 250 }
[D]::mouse_event(4,0,0,0,[IntPtr]::Zero)
