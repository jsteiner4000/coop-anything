# steam-start.ps1: Spiel normal über Steam starten, die Startauswahl mit "Spielen" bestätigen, Nummer des Spiels nach logs/pids-host schreiben
Add-Type 'using System;using System.Runtime.InteropServices;public class D{[DllImport("user32.dll")]public static extern bool SetProcessDPIAware();[DllImport("user32.dll")]public static extern bool GetWindowRect(IntPtr h,out R r);public struct R{public int L,T,Ri,B;}}'
[void][D]::SetProcessDPIAware()
function Get-Dialog { Get-Process steamwebhelper | Where-Object MainWindowTitle -eq 'SurrounDead' }
if (-not (Get-Dialog)) { Start-Process 'steam://rungameid/1645820' }
for ($i = 0; $i -lt 60; $i++) {
  if ($g = Get-Process SurrounDead-Win64-Shipping -ErrorAction SilentlyContinue) { [IO.File]::WriteAllText("$PSScriptRoot\..\logs\pids-host", "$($g.Id)`n"); "Spiel $($g.Id)"; exit }
  if ($d = Get-Dialog) {
    & "$PSScriptRoot\front.ps1" -Id $d.Id | Out-Null
    $r = New-Object D+R; [void][D]::GetWindowRect($d.MainWindowHandle, [ref]$r)
    & "$PSScriptRoot\mouse.ps1" -Id $d.Id -X ($r.L + ($r.Ri - $r.L) * 0.6) -Y ($r.T + ($r.B - $r.T) * 0.925)
  }
  Start-Sleep 1
}
'Spiel nicht gestartet'; exit 1
