#!/usr/bin/env bash
# rejoin.sh: nur das Testspiel des Gasts (unsichtbar) neu starten und wieder beitreten lassen
. tools/lib.sh; taskkill //F //PID $(tail -n1 logs/pids-guest) >/dev/null 2>&1; rm -f logs/guest.log*
for i in $(seq 20); do [ "$(f host)" = "host 1 1 " ] && break; sleep 1; done
KOOP_LOG="$(pwd -W)/logs/guest.log" powershell -NoProfile -ExecutionPolicy Bypass -File tools/start-test.ps1 guest -Unsichtbar | tr -d '\r' > logs/pids-guest
for i in $(seq 40); do bash tools/send.sh guest 2 <<< 'if S.shown("LoadingScreenWidget_C") then return end if S.shown("MenuWidget_C") or S.shown("PressAnyKeyWidget_C") then cmd("t.MaxFPS 30") out("BEREIT") end' 2>/dev/null | grep -q BEREIT && break; sleep .5; done
bash tools/send.sh guest <<< "S.join('9000')" >/dev/null; until_state "host 2 2 | guest 2 2 " 50
