param([int]$Id,[int]$Shots=3,[int]$Wait=4500,[int]$Gap=450)
# shoot.ps1: rechte Maustaste halten (zielen), zielen lassen, links feuern
Add-Type 'using System;using System.Runtime.InteropServices;public class A{[DllImport("user32.dll")]public static extern void mouse_event(uint f,int x,int y,uint d,IntPtr e);[DllImport("user32.dll")]public static extern IntPtr GetForegroundWindow();}'
if ([A]::GetForegroundWindow() -ne (Get-Process -Id $Id).MainWindowHandle) { 'Testfenster nicht vorn'; exit 1 }
$z=[IntPtr]::Zero; [A]::mouse_event(8,0,0,0,$z); Start-Sleep -Milliseconds $Wait
1..$Shots | ForEach-Object { [A]::mouse_event(2,0,0,0,$z); Start-Sleep -Milliseconds 90; [A]::mouse_event(4,0,0,0,$z); Start-Sleep -Milliseconds $Gap }
Start-Sleep -Milliseconds 1200; [A]::mouse_event(16,0,0,0,$z)
