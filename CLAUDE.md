# Coop anything

Koop-Mods für Einzelspieler-Spiele. Ein Ordner pro Spiel unter `Spiele/`, gemeinsames Wissen unter `Wissen/`.

## Vor jedem neuen Spiel lesen
1. `Wissen/01-vorgehen.md`: Reihenfolge, Vorgaben, Regeln
2. `Wissen/02-unreal.md`: nur bei Unreal-Spielen
3. `Wissen/03-steam-start-paket.md`: Verbindung über Steam, Start, Weitergabe
4. `Wissen/04-testen.md`: zwei Spiele auf einem PC, Messen
5. `Wissen/coop-anything/`: Notizen zu rund 135 Spielen (`games_*`) und Anleitungen (`playbook_*`). Zuerst nach dem Spiel und seiner Engine suchen.

Vorlage zum Kopieren ist `Spiele/SurrounDead`. Neue Erkenntnisse, die auch für andere Spiele gelten, gehören nach `Wissen`, nicht nur in den Spielordner.

## Nutzer
Der Nutzer schreibt Deutsch: auf Deutsch und ohne Fachsprache antworten. Lange Dauertests sind unerwünscht.

## SurrounDead
Befehle aus `Spiele/SurrounDead` ausführen:
- Bauen und packen: `powershell -NoProfile -ExecutionPolicy Bypass -File tools/build.ps1 -Package`
- Selbsttest: `build/KoopTunnel.exe selftest | cat`, Testauswertung: `node tools/judge.test.mjs`
- Zwei Testspiele verbinden: `KOOP_LAG=40,15 bash tools/pair.sh`, beenden: `bash tools/stop.sh`
- Installer prüfen: `bash tools/installer-test.sh`
- Nach Spieltests `build/SurrounDead-Koop-Installer.exe install | cat`, denn die Tests legen Testdateien in den Spielordner.
- Stand und offene Punkte: `docs/ergebnis-koop-menue.md`
