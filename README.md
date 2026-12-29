# Coop anything

Hier entstehen Koop-Mods für Einzelspieler-Spiele.

| Ordner | Inhalt |
|---|---|
| `Spiele/SurrounDead` | Koop-Mod für SurrounDead, Testversion 5 |
| `Spiele/<nächstes Spiel>` | Jedes neue Spiel bekommt einen eigenen Ordner |
| `Wissen` | Was wir gelernt haben und beim nächsten Spiel wiederverwenden |

## SurrounDead
Eine gemeinsame Welt über Steam, ohne Portfreigabe. Im Hauptmenü kommt der Knopf „Co-op“ dazu, beitreten können nur Steam-Freunde.
Dabei: gemeinsamer Loot, eigenes Inventar für jeden, Kampf, Autos zu zweit, Karte mit Mitspielern.

![Zu zweit im Spiel](Spiele/SurrounDead/docs/bilder/zu-zweit.png)

Installer bauen (Windows, in `Spiele/SurrounDead`): `powershell -NoProfile -ExecutionPolicy Bypass -File tools/build.ps1 -Package`. Er liegt danach in `build`. Alle Mitspieler brauchen dieselbe Version.
Stand und offene Punkte: [ergebnis-koop-menue.md](Spiele/SurrounDead/docs/ergebnis-koop-menue.md)

Inoffizielles Fanprojekt, ohne Verbindung zu den Entwicklern. Es enthält keine Spieldateien, das Spiel muss gekauft und installiert sein.

## Neues Spiel anfangen
Claude in diesem Ordner öffnen und schreiben: „Mach aus <Spiel> ein Koop-Spiel.“ Claude liest dann zuerst `Wissen`.

## Fremdes Material
`Wissen/coop-anything` stammt aus [cranebeaker/coop-anything](https://github.com/cranebeaker/coop-anything) (MIT-Lizenz, liegt bei).
