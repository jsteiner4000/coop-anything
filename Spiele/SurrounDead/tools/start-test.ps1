# Zwei Spiele auf einem PC: eigene Ordner, UDP statt Steam. Gibt die Nummern von Tunnel und Spiel aus.
param([Parameter(Mandatory)][ValidateSet('host','guest')][string]$Test, [int]$X = 0, [switch]$Unsichtbar)
$ErrorActionPreference = 'Stop'
$win64 = 'E:\SteamLibrary\steamapps\common\SurrounDead\SurrounDead\Binaries\Win64'
$user = "$PSScriptRoot\..\sandbox\$Test"; New-Item -ItemType Directory -Force "$user\koop" | Out-Null
$user = (Resolve-Path $user).Path; $data = "$user\koop"
'befehl.txt', 'tunnel.txt' | ForEach-Object { if (Test-Path "$data\$_") { Remove-Item "$data\$_" } }
$env:KOOP_DIR = $data
$p = Start-Process "$win64\SurrounDead-Win64-Shipping.exe" -WorkingDirectory $win64 -PassThru -ArgumentList (@('-nosteam', '-MULTIHOME=127.0.0.1', "-userdir=`"$user`"", '-windowed', '-ResX=960', '-ResY=540', "-WinX=$X", '-WinY=40', '-nosplash') + $(if ($Unsichtbar) { "-RenderOffScreen", "-nosound" } else { @() }))
$t = Start-Process "$PSScriptRoot\..\build\KoopTunnel.exe" "serve --dir `"$data`" --pid $($p.Id) --transport udp --port $(@{ host = 9000; guest = 9001 }[$Test])" -PassThru -WindowStyle Hidden
$t.Id; $p.Id
