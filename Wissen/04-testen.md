# Testen

Werkzeuge in `Spiele/SurrounDead/tools`, Testhilfen im Spiel in `mod/dev`.

- **Zwei Spiele auf einem PC:** getrennte Ordner mit `-userdir`, Verbindung über UDP statt Steam (`start-test.ps1`, `pair.sh`).
- **Unsichtbar testen:** `hidden.sh` startet beide Spiele ohne Fenster und Ton, Bilder mit `cmd("Shot showui")` landen in `sandbox/<Rolle>/Saved/Screenshots`. Stört den Nutzer nicht.
- **Spiellogik lesen:** `tools/bp/read.sh` und `show.sh` zeigen die Blueprints als Text.
- **Internet nachstellen:** `KOOP_LAG=40,15`. Ohne Verzögerung bleibt Zittern unsichtbar.
- **Im laufenden Spiel nachsehen:** `send.sh host|guest` führt Lua im Spiel aus. So findet man heraus, wie Dinge heißen, und probiert Lösungen ohne Neustart.
- **Knöpfe drücken:** `press('Text')` in `mod/dev/menu.lua`. Vollbild nimmt nur echte Mausklicks an (`mouse.ps1`).
- **Echter Steam-Start:** `steam-start.ps1`. Nutzt die echten Spielstände, vorher sichern.
- **Installieren und Entfernen:** `installer-test.sh` mit nachgemachtem Spielordner. Das Fenster bedient und fotografiert `installer-window.ps1`.

## Regeln
- Nie testen, während der Nutzer selbst spielt: vorher `tasklist` prüfen. Nur Spiele beenden, die der Test gestartet hat.
- Immer vorher und nachher messen. Zombies haben zufälliges Leben, ein einzelner Wert sagt nichts.
- Immer beide Seiten prüfen, Host und Gast, auch mit frischer Figur und nach spätem Beitritt.
- Nach dem Versetzen einer Figur einige Sekunden warten, bis der Gast die Umgebung geladen hat. Gemerkte Objekte vor jedem Zugriff mit `S.valid` prüfen, sonst stürzt das Testspiel ab.
- Beide Bilder nebeneinander ansehen: So fiel das falsche Wetter auf.
- Echte Spielstände vor und nach dem Test vergleichen (`save-hash.sh`).
- Zwei Spiele auf einem PC ersetzen den Test mit einem Freund nicht.
