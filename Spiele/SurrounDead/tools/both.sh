#!/usr/bin/env bash
# both.sh: beide Testspiele gleichzeitig ins Hauptmenü bringen
bash tools/stop.sh
bash tools/start.sh host 0 2>/dev/null & sleep 3; bash tools/start.sh guest 970 2>/dev/null & wait
