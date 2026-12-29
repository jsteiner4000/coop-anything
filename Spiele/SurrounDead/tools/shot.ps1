Add-Type -AssemblyName System.Drawing
Add-Type 'using System;using System.Runtime.InteropServices;public class W{[DllImport("user32.dll")]public static extern bool PrintWindow(IntPtr h,IntPtr d,uint f);[DllImport("user32.dll")]public static extern bool GetWindowRect(IntPtr h,out R r);[DllImport("user32.dll")]public static extern bool SetProcessDPIAware();public struct R{public int L,T,Ri,B;}}'
[void][W]::SetProcessDPIAware()
$root = Split-Path $PSScriptRoot
foreach ($p in Get-Process SurrounDead-Win64-Shipping) {
  $r = New-Object W+R; [void][W]::GetWindowRect($p.MainWindowHandle, [ref]$r)
  $b = New-Object Drawing.Bitmap ($r.Ri-$r.L), ($r.B-$r.T); $g = [Drawing.Graphics]::FromImage($b); $h = $g.GetHdc()
  [void][W]::PrintWindow($p.MainWindowHandle, $h, 2); $g.ReleaseHdc($h); $b.Save("$root\logs\shot-$($p.Id).png")
  "$($p.Id) $($b.Width)x$($b.Height)"
}
