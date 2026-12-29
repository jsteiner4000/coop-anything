#!/usr/bin/env bash
# start.sh host|guest [x]: ein Testspiel samt Tunnel starten und bis zum echten Hauptmenü bringen
W="E:/SteamLibrary/steamapps/common/SurrounDead/SurrounDead/Binaries/Win64/ue4ss/Mods/Koop/Scripts"
cp mod/Koop/Scripts/*.lua mod/dev/dev.lua "$W/"; rm -f logs/$1.log*
KOOP_LOG="$(pwd -W)/logs/$1.log" powershell -NoProfile -ExecutionPolicy Bypass -File tools/start-test.ps1 $1 -X ${2:-0} | tr -d '\r' > logs/pids-$1
for i in $(seq 25); do
  a=$(bash tools/send.sh $1 3 < mod/dev/menu.lua); case "$a" in *MENUE*) break;; *TASTE*) [ -z "$k" ] && { sleep 2; bash tools/click.sh $1 key 75; k=1; sleep 2; };; esac; sleep .5
done
echo "$1 im Menü nach $i s"
