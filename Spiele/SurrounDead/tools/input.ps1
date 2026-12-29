# input.ps1: Taste oder Mausklick an ein Testfenster schicken, ohne Maus und Tastatur des Nutzers zu bewegen
param([int]$Id, [int]$Key = 0, [int]$X = -1, [int]$Y = -1)
Add-Type 'using System;using System.Runtime.InteropServices;public class I{[DllImport("user32.dll")]public static extern bool PostMessage(IntPtr h,uint m,IntPtr w,IntPtr l);}'
$h = (Get-Process -Id $Id).MainWindowHandle
function Send-Msg($m, $w, $l) { [void][I]::PostMessage($h, $m, [IntPtr]$w, [IntPtr]$l) }
if ($Key) { Send-Msg 0x100 $Key 1; Start-Sleep -Milliseconds 80; Send-Msg 0x101 $Key 0xC0000001 }
if ($X -ge 0) { $l = ($Y -shl 16) -bor $X; Send-Msg 0x200 0 $l; Start-Sleep -Milliseconds 120; Send-Msg 0x201 1 $l; Start-Sleep -Milliseconds 80; Send-Msg 0x202 0 $l }
