#!/usr/bin/env bash
# world-diff.sh: stehen auf beiden Seiten dieselben Camps, Verstecke und Kisten?
for r in host guest; do { echo "LOGP='$(pwd -W)/logs/world-$r.txt'"; cat mod/dev/world-list.lua; } | bash tools/send.sh $r 40 >/dev/null & done; wait
for r in host guest; do tr -d '\r' < logs/world-$r.txt | grep "${1:-Prefab_}" | sort > logs/ws-$r.txt; done
echo "$1: gleich $(comm -12 logs/ws-host.txt logs/ws-guest.txt | wc -l) | nur Host $(comm -23 logs/ws-host.txt logs/ws-guest.txt | wc -l) | nur Gast $(comm -13 logs/ws-host.txt logs/ws-guest.txt | wc -l)"
