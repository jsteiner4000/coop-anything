#!/usr/bin/env bash
# stop.sh: alle selbst gestarteten Testspiele beenden (die Tunnel beenden sich mit)
for p in $(cat logs/pids-* 2>/dev/null); do taskkill //F //PID $p >/dev/null 2>&1; done; rm -f logs/pids-*; sleep 1
