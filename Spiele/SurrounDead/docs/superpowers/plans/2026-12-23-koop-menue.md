# Koop-Menü

**Ziel:** Hosten und Beitreten im Hauptmenü wie im freigegebenen Entwurf `docs/entwurf/koop-menue.html`.

**Befunde:** Menüzeile lässt sich in `MenuWidget_C.Buttons` einfügen, Klicks meldet ein Hook auf `ButtonWidget_C`. Das Speichermodul trennt Benutzer: `EMSFunctionLibrary:SetCurrentSaveUserName("KoopGast")` schreibt nach `SaveGames/Users/KoopGast`, der eigene Spielstand bleibt gleich. Das ersetzt `-userdir`, weil die Rolle erst im Spiel feststeht.

**Ablauf:** `koop.ps1 start` sichert Spielstände, startet Spiel und Tunnel (`serve`) und schließt sich. Menü und Tunnel sprechen über zwei Dateien im Ordner `KOOP_DIR`:
- `befehl.txt` (Mod schreibt): `<nr> host` | `<nr> join <SteamID64>` | `<nr> stop`
- `tunnel.txt` (Tunnel schreibt): Zeile 1 Status `idle|waiting|connected n|error Text`, Zeile 2 eigener Name, danach je Freund `id<TAB>hostet 0/1<TAB>Name`

**Schritte:** 1 Tunnel `serve` mit Test · 2 `session.lua`: Rolle zur Laufzeit, Welt laden, Gast-Benutzer · 3 `menu.lua` · 4 `players.lua`: Namen und Meldungen · 5 Startskript, Tests, Paket.

**Prüfen:** gleiche Prüfungen wie Stufe 1 über das Menü; Spielstand des Gastes unverändert; bestehende Welt und neue Welt hosten; Steam aus; Host weg; zurück ins Menü und erneut beitreten.
**Nicht dabei:** Lebensbalken des Mitspielers (kommt mit Stufe 2).
