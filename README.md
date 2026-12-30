# Coop anything

Hier entstehen Koop-Mods für Einzelspieler-Spiele.

| Ordner | Inhalt |
|---|---|
| `Spiele/SurrounDead` | Koop-Mod für SurrounDead, Testversion 5 |
| `Spiele/<nächstes Spiel>` | Jedes neue Spiel bekommt einen eigenen Ordner |
| `Wissen` | Was wir gelernt haben und beim nächsten Spiel wiederverwenden |

## SurrounDead
Eine gemeinsame Welt über Steam, ohne Portfreigabe. Im Hauptmenü kommt der Knopf „Co-op“ dazu, beitreten können nur Steam-Freunde.
Dabei: gemeinsamer Loot, eigenes Inventar für jeden, Kampf, Autos zu zweit, Karte mit Mitspielern und Loot (F9), Händler, Bauen, Schlafen und gespeicherter Fortschritt für jeden.

![Zu zweit im Spiel](Spiele/SurrounDead/docs/bilder/zu-zweit.png)

**[Installer herunterladen](https://github.com/jsteiner4000/coop-anything/raw/main/Download/SurrounDead-Koop-Installer.exe)** (Windows, Testversion 5)

1. Spiel schließen, Installer starten und einrichten lassen. Er lädt dabei den Mod-Lader UE4SS von dessen offizieller Seite.
2. SurrounDead normal über Steam starten und im Hauptmenü „Co-op“ wählen.

Der Installer ist nicht signiert, Windows kann deshalb warnen. Wer ihm nicht vertraut, baut ihn selbst aus dem Quelltext. Entfernen geht über denselben Installer.

Selbst bauen (Windows, in `Spiele/SurrounDead`): `powershell -NoProfile -ExecutionPolicy Bypass -File tools/build.ps1 -Package`. Er liegt danach in `build`. Alle Mitspieler brauchen dieselbe Version.
Stand und offene Punkte: [ergebnis-koop-menue.md](Spiele/SurrounDead/docs/ergebnis-koop-menue.md)

Inoffizielles Fanprojekt, ohne Verbindung zu den Entwicklern. Es enthält keine Spieldateien, das Spiel muss gekauft und installiert sein.

## Neues Spiel anfangen
Claude in diesem Ordner öffnen und schreiben: „Mach aus <Spiel> ein Koop-Spiel.“ Claude liest dann zuerst `Wissen`.

## Fremdes Material
`Wissen/coop-anything` stammt aus [cranebeaker/coop-anything](https://github.com/cranebeaker/coop-anything) (MIT-Lizenz, liegt bei).
