#!/usr/bin/env bash
# hidden.sh [Spielstand]: beide Testspiele ohne Fenster und Ton starten und verbinden. Stört den Nutzer nicht: keine Maus, keine Tasten, kein Vordergrund.
. tools/lib.sh; bash tools/stop.sh
W="E:/SteamLibrary/steamapps/common/SurrounDead/SurrounDead/Binaries/Win64/ue4ss/Mods/Koop/Scripts"
cp mod/Koop/Scripts/*.lua mod/dev/dev.lua "$W/"; rm -f logs/host.log* logs/guest.log*
for r in host guest; do KOOP_LOG="$(pwd -W)/logs/$r.log" powershell -NoProfile -ExecutionPolicy Bypass -File tools/start-test.ps1 $r -Unsichtbar | tr -d '\r' > logs/pids-$r; done
powershell -NoProfile -Command "foreach(\$i in $(cat logs/pids-* | paste -sd,)){ (Get-Process -Id \$i).PriorityClass='BelowNormal' }"
for r in host guest; do for i in $(seq 40); do bash tools/send.sh $r 2 <<< 'if S.shown("LoadingScreenWidget_C") then return end if S.shown("MenuWidget_C") or S.shown("PressAnyKeyWidget_C") then cmd("t.MaxFPS 30") out("BEREIT") end' | grep -q BEREIT && break; sleep .5; done 2>/dev/null; echo "$r bereit ($i)"; done
bash tools/send.sh host <<< "S.host('${1:-SaveSlot}')" >/dev/null
for i in $(seq 60); do [ "$(f host)" = "host 1 1 " ] && break; sleep .5; done
bash tools/send.sh guest <<< "S.join('9000')" >/dev/null; until_state "host 2 2 | guest 2 2 " 50
bash tools/send.sh host <<< 'for _,p in ipairs(S.characters(localPC():GetWorld())) do p.bCanBeDamaged=false end' >/dev/null
