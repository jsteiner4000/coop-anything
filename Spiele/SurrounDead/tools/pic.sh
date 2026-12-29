#!/usr/bin/env bash
# pic.sh host|guest name: Bild des Testspiels nach logs/name.png
rm -f logs/shot-*; powershell -NoProfile -ExecutionPolicy Bypass -File tools/shot.ps1 >/dev/null; mv logs/shot-$(tail -n1 logs/pids-$1).png logs/$2.png; rm -f logs/shot-*
