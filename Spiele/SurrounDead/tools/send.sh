#!/usr/bin/env bash
# send.sh host|guest [sekunden]: Lua von stdin im Spiel ausführen, Ausgabe zeigen, sobald sie da ist
o="logs/$1.log.out"; n=$(wc -l < "$o" 2>/dev/null || echo 0)
cat > "logs/$1.tmp" && mv "logs/$1.tmp" "logs/$1.log.cmd.lua"
for ((i=0;i<${2:-10}*4;i++)); do tail -n +$((n+1)) "$o" 2>/dev/null | grep -qE ' (OK|FEHLER|SYNTAX) ' && break; sleep .25; done
tail -n +$((n+1)) "$o"
