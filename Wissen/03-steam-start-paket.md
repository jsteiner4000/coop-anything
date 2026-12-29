# Steam-Verbindung, Start und Paket

## Verbindung: KoopTunnel (`Spiele/SurrounDead/tunnel`)
Kleines C#-Programm, gebaut mit dem Compiler, der in Windows steckt. Es reicht die Netzwerkpakete des Spiels über Steam an den Freund weiter: keine Portfreigabe, kein eigener Server, nur Steam-Freunde.
Menü und Tunnel sprechen über zwei Textdateien: `befehl.txt` (host, join, stop) und `tunnel.txt` (Zustand, Freundesliste).
Der Übertragungsteil ist nicht an SurrounDead gebunden. Er passt für jedes Steam-Spiel, dessen Netzwerk über UDP läuft.

**Für ein neues Spiel anpassen:**
- `SteamTransport.cs`: Steam-Nummer `1645820`
- `Program.cs`: Name des Spielprogramms, Ordner, Spielstände, Startparameter, Pfad zur `steam_api64.dll`, Ports 7777 und 7788
- `installer/Setup.cs`: Steam-Nummer, Spielordner, Mod-Lader

## Start
Der Mod zeigt beim normalen Steam-Start nur den Knopf „Co-op“. Ein Klick startet KoopTunnel. Es wartet, bis das Spiel zu ist, sichert die Spielstände und startet es im Koop-Modus neu (`restart.lua`, `Program.cs`).
- So muss niemand in Steam etwas eintragen, und wer allein spielt, merkt nichts.
- Das Spiel schließt sich erst, wenn KoopTunnel geantwortet hat. Sonst bleibt es offen und meldet einen Fehler.
- Die Startauswahl von Steam (etwa DirectX 11) wird übernommen.
- Startet das Spiel ein fremdes Programm (etwa Chrome), hält Steam es für das laufende Spiel und blockiert den nächsten Start.

## Installer (`installer/`)
Eine einzige Datei mit Fenster, gebaut mit dem Compiler von Windows. Sie findet das Spiel über Steam, lädt den Mod-Lader von der offiziellen Adresse, prüft seine Prüfsumme und legt Koop dazu. Dieselbe Datei aktualisiert und entfernt.
- Die frühere Zip mit Skripten war umständlicher: Ein Doppelklick direkt in der Zip klappte nicht.
- Das Programm ist nicht signiert. Nach dem Herunterladen kann Windows warnen: „Weitere Informationen“, „Trotzdem ausführen“.
- Mit `install` oder `uninstall` läuft es ohne Fenster, auf Wunsch mit einem anderen Spielordner (für Tests).
- Beide Spieler brauchen dieselbe Version. Geprüft wird das bisher nicht.
