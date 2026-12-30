# Unreal-Spiele

Gelernt an SurrounDead (Unreal 5.6, Mod-Lader UE4SS v4.0.0, Mod in Lua). In anderen Unreal-Spielen neu prüfen.

## Grundidee
Unreals eigenes Netzwerk steckt oft noch im Einzelspieler-Spiel. Der Host öffnet seine Welt als Server, der Gast verbindet sich. Figuren, Gegner und vieles mehr überträgt Unreal dann selbst.
- Hosten: `OpenLevel(<Karte>, "listen")`, beitreten: `OpenLevel("127.0.0.1:<Port>")`
- Vorher in `GameEngine.NetDriverDefinitions` den Treiber auf `/Script/OnlineSubsystemUtils.IpNetDriver` stellen
- Startparameter `-nosteam` (sonst startete kein Netzwerktreiber) und `-MULTIHOME=127.0.0.1` (Server nur auf diesem PC). Beide wirken nur beim Programmstart.

Code: `Spiele/SurrounDead/mod/Koop/Scripts/session.lua`

## Die wichtigste Falle
Ein Einzelspieler-Spiel kennt nur „den Spieler“, und das ist immer der Host. Fast alle Fehler kamen daher:

| Fehler | Ursache | Lösung in |
|---|---|---|
| Gast hat keine Figur | Spiel erzeugt nur die eigene | `session.lua` |
| Tod des Gasts nimmt dem Host die Figur weg | Respawn gilt „dem Spieler“ | `actions.lua`, `guest.lua` |
| Waffe des Gasts gesperrt, „Item durability too low“ | Gast kennt seine Ausrüstung nicht | `items.lua` |
| Gewehr des Gasts macht 1 Schaden | Host sucht die Werte im eigenen Inventar (`FindStat`) | `items.lua` |
| Neue Welt überschreibt alten Spielstand | Speicherplatz gehört „dem Spieler“ | `session.lua` |

## Weitere Fallen
- **Gast zittert:** Das Spiel übertrug die Kapsel der Figur zusätzlich zur Bewegung. `CapsuleComponent.bReplicates` aus.
- **Kleidung fehlt nach spätem Beitritt:** Modelle beim Gast selbst neu anlegen (`outfit.lua`).
- **Kisten und Beute unterscheiden sich:** Jeder würfelt selbst. Nur der Host darf erzeugen (`world.lua`).
- **Leichen fehlen beim Gast:** `bAlwaysRelevant` beim Host setzen, den Körper beim Gast selbst fallen lassen (`corpses.lua`).
- **Absturz in UE4SS:** Schleifen nur im Spiel-Thread, `LoopInGameThreadWithDelay`.
- **Eigene Nachrichten:** zum Host `PlayerController:ServerExecRPC(text)`, zum Gast `ClientMessage`, mitlesen per Hook (`net.lua`). Den Text im Hook nie leeren, das trennt die Verbindung.
- **Wesen auf beiden Rechnern zuordnen:** Nummer in `Character.AnimRootMotionTranslationScale` verstecken, der Wert wird übertragen (`beings.lua`).
- **Gegner sehen beim Gast anders aus:** Das Spiel würfelt verzögert auf jedem Rechner. Chancen beim Gast auf 0, Art des Hosts erst danach übernehmen. Modellhöhe mit `CacheInitialMeshOffset` festhalten.
- **Mitfahrer sitzen in der Automitte:** Der Platz wird nicht übertragen, wenn die Kapsel nicht überträgt. Platznummer selbst senden (`vehicle.lua`), besetzte Autos `bAlwaysRelevant`.
- **Schwimmen gilt für alle:** Das Spiel schaltet die ganze Welt auf Wasser. `NavAgentProps.bCanSwim` je Figur setzen (`water.lua`).
- **Waffe beim Gast gesperrt („muzzle blocked“):** Die Hülle der eigenen Waffe ist beim Gast noch an (`items.lua`).
- **Wetter (Ultra Dynamic Weather):** Beim Beitritt blendet es minutenlang über, `Change Timer` vorstellen (`world.lua`).
- **`LaunchURL`** startet keine Programme, sondern öffnet sie im Browser. `os.execute` nehmen.

## Menü im Spielstil
`ui.lua` baut Knöpfe und Texte aus den Bausteinen des Spielmenüs, `menu.lua` fügt „Co-op“ ins Hauptmenü ein. Bei einem neuen Spiel ändern sich vor allem die Namen der Menü-Bausteine.

## Aus SurrounDead: „der Spieler“ ist immer Spieler 0
- Bauen, Betten, Aufträge, Erfahrung und Speichern meinen in Einzelspieler-Spielen `GetPlayerCharacter(0)`. Beim Host nach dem Aufruf erkennen, wer es war, zurücknehmen und dem Gast als Nachricht schicken.
- Knöpfe wie „Respawn“ und „Laden“ entfernen oft alle Figuren der Klasse, also auch die der Gäste. Tod des Hosts mit lebendem Gast immer testen.
- Hat der Host kurz keine Figur, liefert `GetDistanceTo` 0: Orte gelten als entdeckt und geben Punkte.
- Narrative-Gespräche beginnt nur der Host (`BeginDialogue` auf der Komponente des Gasts), das Fenster muss der Gast selbst anlegen.
- EasyMultiSave stürzt beim Speichern auf dem Gast ab. Speichern dort überall sperren.
- Ein entferntes Objekt ist in Lua noch „gültig“ und meldet Ort 0/0: `bActorIsBeingDestroyed` prüfen.
- Kartenanzeigen nie nach Augenmaß prüfen: Achsen können vertauscht sein, mit der Rechenfunktion des Spiels vergleichen.
- Rechtsklick-Aktionen im Inventar (zerreißen, reparieren) ändern oft nur die eigene Kopie. Beim Gast bleiben dann Platzhalter liegen, die sich nicht bewegen lassen: beim Host nachholen und unbekannte Kennungen beim Gast entfernen.
- Reihenfolge der Angaben einer Spielfunktion nie raten: mit `ForEachProperty` auf der Funktion auslesen.
- EasyMultiSave hält jeden Unterordner von `SaveGames` für einen Spielstand. Eigene Daten als einzelne Datei ablegen, nie als Ordner.
- Eigene Knöpfe in einem Spielknopf: den alten mit `OnClicked:Clear()` stumm schalten, sonst löst ein Klick daneben noch die alte Funktion aus.
