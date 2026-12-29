#!/usr/bin/env bash
# run-jitter.sh host|guest name "tasten": eine Figur mit echten Tasten bewegen, beide Seiten auswerten
. tools/lib.sh; P=$(tail -n1 logs/pids-$1)
powershell -NoProfile -ExecutionPolicy Bypass -File tools/front.ps1 -Id $P; press $1 Resume >/dev/null; sleep .5 # Fensterwechsel öffnet das Pausenmenü
for r in host guest; do bash tools/send.sh $r < mod/dev/record.lua >/dev/null; done
powershell -NoProfile -ExecutionPolicy Bypass -Command "& tools/hold.ps1 -Id $P -Keys $3 -Ms 4000"
for r in host guest; do bash tools/send.sh $r <<< "RECON=false local f=io.open('$(pwd -W)/logs/rec-$2-$r.txt','w') f:write(table.concat(REC,'\n')) f:close()" >/dev/null; done
o=guest; [ $1 = guest ] && o=host
echo "$2 · sieht sich selbst ($1): $(node tools/jitter.mjs logs/rec-$2-$1.txt 1)"
echo "$2 · der andere sieht ($o):  $(node tools/jitter.mjs logs/rec-$2-$o.txt 0)"
