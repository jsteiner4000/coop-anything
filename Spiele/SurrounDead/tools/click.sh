#!/usr/bin/env bash
# click.sh host|guest x y | click.sh host|guest key code
P=$(tail -n1 logs/pids-$1); [ "$2" = key ] && a="-Key $3" || a="-X $2 -Y $3"
powershell -NoProfile -ExecutionPolicy Bypass -File tools/input.ps1 -Id $P $a
