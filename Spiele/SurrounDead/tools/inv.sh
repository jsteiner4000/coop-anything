#!/usr/bin/env bash
# inv.sh: Inventare beider Spieler anzeigen, wie Host und Gast sie kennen
for r in host guest; do bash tools/send.sh $r < mod/dev/inv.lua | cut -c10- | grep -v "^OK"; done
