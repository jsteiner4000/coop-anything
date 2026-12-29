#!/usr/bin/env bash
# pair.sh: beide Testspiele starten und in dieselbe Welt bringen, unverwundbar, 90 Bilder/s
. tools/lib.sh; bash tools/both.sh; hosting; joining; until_state "host 2 2 | guest 2 2 " 25
bash tools/send.sh host <<< 'cmd("t.MaxFPS 90") for _,p in ipairs(S.characters(localPC():GetWorld())) do p.bCanBeDamaged=false end' >/dev/null
bash tools/send.sh guest <<< 'cmd("t.MaxFPS 90")' >/dev/null
