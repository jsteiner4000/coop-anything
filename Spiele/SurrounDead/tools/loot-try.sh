#!/usr/bin/env bash
# loot-try.sh host|guest Winkel ms: Figur vor BOX stellen (tools/lua/facebox.lua), zielen, F halten, Bilder davor und danach
role=$1; P=$(tail -n1 logs/pids-$role)
{ echo "WHO='$role' SIDE=$2"; cat tools/lua/place.lua; } | bash tools/send.sh host >/dev/null
powershell -NoProfile -ExecutionPolicy Bypass -File tools/front.ps1 -Id $P >/dev/null; sleep 1.2
for i in 1 2 3 4; do bash tools/send.sh $role < tools/lua/look.lua >/dev/null; done; sleep .7; bash tools/pic.sh $role i-$role-a
powershell -NoProfile -ExecutionPolicy Bypass -File tools/hold.ps1 -Id $P -Keys 70 -Ms ${3:-1500}; sleep 2; bash tools/pic.sh $role i-$role-b
bash tools/send.sh host <<< 'out("Fächer beim Host",#BOX.BP_JigMultiplayer.MainJigContainers)' | cut -c10- | grep -v "^OK"
