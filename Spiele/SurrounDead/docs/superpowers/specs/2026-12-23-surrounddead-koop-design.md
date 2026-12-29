# SurrounDead-Koop: Entwurf

Stand: 2026-12-23. Vom Nutzer im Chat freigegeben ("Entwurf passt").

## Ziel und Grund
Der Nutzer will SurrounDead mit Freunden spielen und dafür einen eigenen Mod statt SurrounSync.
Annahme (nicht bestätigt): privat unter Freunden, bis zu 4 Spieler. Was der Mod anders machen soll als SurrounSync, ist noch offen.

## Ablauf für die Spieler
Einer hostet, Freunde treten über Steam bei, ohne Portfreigabe. Vor jedem Beitritt wird der Spielstand gesichert.

## Aussehen (Vorgabe des Nutzers, sehr wichtig)
- Das Spiel sieht aus wie vorher: Grafik, Menüs und HUD bleiben unverändert, der Mod ergänzt nur den Multiplayer-Teil.
- Alles Neue (Koop-Menü, Einladungen, Namensschilder, Meldungen) ist hübsch und sorgfältig gestaltet und passt zum Stil des Spiels: dessen Schriften, Farben und Bedienelemente verwenden.
- Mitspieler sehen vollständig aus: richtige Kleidung, Haare, Waffe und Animationen, keine nackten Platzhalterfiguren.
- Keine Testfenster, Konsolen oder Debugtexte in der fertigen Version.
- Vor dem Bau des Koop-Menüs bekommt der Nutzer einen Bildentwurf zur Freigabe.

## Stufen
1. **Sehen:** zwei Spieler in derselben Welt, mit Bewegung, Kleidung und Waffe.
2. **Kämpfen:** gemeinsame Zombies, Treffer und Tode zählen für beide. Danach entscheiden, ob es weitergeht.
3. **Überleben:** Beute, Kisten, Türen, Uhrzeit, Tod und Wiedereinstieg.
4. **Ausbauen:** Autos, Basisbau, bis zu 4 Spieler.

**Nicht dabei:** Quests, Händler, PvP, Sprachchat.
**Darf nicht passieren:** beschädigte Spielstände; ein Mod, für den man den Virenschutz abschalten muss.

## Ansätze
| Weg | Vorteil | Nachteil |
|---|---|---|
| A: Unreals eigenes Netzwerk (Listen-Server) | Unreal überträgt Figuren und Funktionsaufrufe selbst | ungewiss im fertigen Spiel |
| B: Host gibt die Welt vor, eigener Abgleich | bewährt, Steam ohne Portfreigabe | jedes System einzeln |
| C: SDO weiterbauen | schnellster Start | eigener Server, Portfreigabe, viele Fehler |

**Gewählt:** A kurz ausprobieren, sonst B mit SDO als Nachschlagewerk.

## Befunde
- Installiert: Build 26730515, Unreal 5.6 (CL 44394996), `E:\SteamLibrary\steamapps\common\SurrounDead`.
- Die Exe enthält Texte zu `IpNetDriver`, `SteamSocketsNetDriver`, `OnlineSubsystemSteam`, `PendingNetGame`, `?listen`. Das zeigt, dass der Code vermutlich da ist, nicht dass er funktioniert.
- `BP_PlayerCharacter` hat laut SDO-Dump 30 `Svr_`-, 23 `MC_`- und 19 `OnRep_`-Funktionen.
- `BP_SurroundeadGameMode` erbt von `AGameModeBase`; die Figur entsteht aber über `SD_GameInstance` (`GameMode_SpawnPlayer`, `Survival_SpawnPlayer`). Wahrscheinlich muss der Mod die Figur des Gastes selbst erzeugen.
- Karten: `LongdownValley`, `Entry`, `MainMenu`, `ShootingRange`, `TutorialWorld`, `VehiclePlayground`.

## Rahmenbedingungen
- UE4SS v4.0.0 (MIT) als Mod-Lader; der Mod selbst in Lua, weil kein C++-Compiler installiert ist.
- Kein Code von SurrounSync (alle Rechte vorbehalten). Code aus SDO nur, wenn der Mod dann unter AGPL-3.0 steht.
- Keine Spieldateien verändern oder weitergeben, nur Dateien hinzufügen.
- Jeder Spieler braucht das Spiel selbst und dieselbe Version.
