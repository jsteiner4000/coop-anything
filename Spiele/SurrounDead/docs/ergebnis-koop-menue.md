# Ergebnis: Koop-Menü (23.12.2026)

Zwei Spiele auf einem PC, Tunnel über UDP statt Steam. Knöpfe wurden im Spiel ausgelöst, die erste Zeile „Co-op“, Gehen, Esc und Waffentaste zusätzlich mit echten Eingaben.

Bestanden:
- Vorhandene Welt und neue Welt (über den Charaktereditor des Spiels) hosten, beitreten vor und nach dem Laden
- Gewählte Welt wird geladen, Ausrüstung nach Speichern und Laden identisch
- Neue Welten bekommen einen eigenen Spielstand (`Coop_n`), vorhandene bleiben Byte für Byte gleich
- Gast geht, kommt wieder; Host geht ins Menü; Host-Spiel beendet: Gast mit Meldung im Menü nach etwa 20 s
- Gast stirbt und steigt wieder ein, Host behält Figur und Ausrüstung
- Spielstand des Gasts unverändert (Prüfsummen)
- 50 s Bewegung beider Seiten, `judge.mjs`: pass
- Paket: installieren, mit echtem Steam starten (Status idle, waiting, idle), Tunnel endet mit dem Spiel, deinstallieren; Defender ohne Fund

Eigenheiten des Spiels, die der Mod ausgleicht (es kennt nur „den Spieler“, also immer den Host):
- Respawn des Gasts erzeugte eine neue Figur für den Host; Tod des Gasts nahm dem Host die Figur weg
- „Quit To Main Menu“ ließ den Server offen
- Eine neue Welt speicherte in den vorhandenen Spielstand

Offen:
- Übertragung zwischen zwei echten Steam-Konten
- Kampf, Beute, Türen, Autos, Karte und Aufträge beim Gast (Karte und Aufträge fehlten in seiner Anzeige)
- Tod des Hosts mit Gast in der Welt nur einmal beobachtet, „Load A Previous Save“ beim Hosten gar nicht

## Nachtrag: Zittern des Gasts
Test mit echtem Freund über Steam: alles lief, nur der Gast zitterte. Nachgestellt mit simuliertem Internet (`KOOP_LAG=40,15`, Ping etwa 130 ms) und `tools/run-jitter.sh`.
- Ursache: Das Spiel überträgt die Kapsel der Figur (`CapsuleComponent.bReplicates`) zusätzlich zur Bewegung. Die verspätete Position setzte den Gast ständig zurück.
- Gast bei sich selbst: Unruhe 125 bis 180 %, über 40 Rücksprünge in 2,5 s; danach 4 bis 9 %, keine (Host: 5 %). Gegenprobe bestätigt.
- Host sieht den Gast: 22 % auf 16 % durch `p.NetEnableMoveCombining 0` beim Gast.
- Nicht gemessen: Zombies, Autos, Paketverlust, die neue Fassung über echtes Steam.

## Nachtrag: Waffen, gemeinsamer Loot, getrennte Inventare
Zwei Spiele auf einem PC, `KOOP_LAG=40,15`. Leben von Zombies ist zufällig (etwa 70 bis 110), deshalb immer vorher und nachher gemessen.
- „Item durability too low“: Der Gast kannte seine Ausrüstung nicht. Behoben, Messer 102 auf 87, Abnutzung auf beiden Seiten gleich, auch mit neuer Figur.
- Gewehr des Gasts: war gesperrt und traf mit 1 Schaden (der Host suchte die Werte in seinem eigenen Inventar). Jetzt 46 pro Schuss, Host zum Vergleich 48.
- Camps, Kisten und Gegenstände am Boden kommen vom Host und sind bei beiden gleich. Entnommenes fehlt bei beiden, das Inventar des anderen bleibt unverändert.
- Tote Zombies fallen beim Gast um und lassen sich durchsuchen. Tote Banditen konnten das schon.
- Offen: Gewehr hängt beim Gast auch beim Zielen nach unten, er kann dicht an Wänden schießen; Lebensbalken von Zombies beim Gast stimmt nicht; Leichen, die weit weg vom Gast entstanden, sieht er nicht; Ablegen mit der Maus, Bosse, Türen, Autos ungetestet.

## Nachtrag: Start über Steam (Testversion 4)
Der normale Steam-Start zeigt nur den Knopf „Co-op“. Ein Klick startet das Spiel über `KoopTunnel.exe` im Koop-Modus neu, weil `-nosteam` und `-MULTIHOME` nur beim Programmstart wirken.
- Geprüft mit echtem Steam-Start: Klick, 9 s später lief das Spiel neu, Sicherung vollständig, Tunnel `idle`, Koop-Seite offen, nach dem Ende kein Tunnel übrig. Spielstände unverändert.
- Startet das Programm nicht, bleibt das Spiel offen und der Knopf meldet „Co-op failed“ (beobachtet).
- Startauswahl von Steam (DirectX 11, Vulkan) wird übernommen: nur im Selbsttest geprüft.
- `KismetSystemLibrary:LaunchURL` startet keine Programme, sondern öffnet sie im Browser. Deshalb `os.execute`.

## Nachtrag: Installer (29.12.2026)
Ein Programm mit Fenster ersetzt die Zip mit Skripten, der Mod selbst ist unverändert (Testversion 4).
- `tools/installer-test.sh`: 7 von 7 (ohne Spiel, fremder Mod-Lader, installieren, aktualisieren, entfernen mit und ohne andere Mods).
- Im echten Spielordner über das Fenster entfernt und neu installiert, Spielstände unverändert, Defender ohne Fund.
- Nicht geprüft: die Warnung von Windows nach dem Herunterladen, ein fremder PC.

## Nachtrag: Testversion 5 (30.12.2026)
Zwei Spiele auf einem PC, ohne echtes Steam. Mit Internetverzögerung (`KOOP_LAG=40,15`) nur Autos und Zielen geprüft.
- Autos: bis zu vier Leute, der erste fährt, beim Aussteigen rutscht der Nächste nach. Geprüft (`tools/car-test.sh` und Einzeltests): Gast fährt, Host fährt, Wechsel, Aussteigen, Tod am Steuer, Verbindungsabbruch am Steuer, 600 m Entfernung.
- Karte: beim Gast vorhanden, beim Öffnen auf die eigene Figur gerichtet, Mitspieler mit Name und Pfeil, auch ohne GPS.
- Schwimmen: auf beiden Rechnern gleich, wer an Land steht, bleibt an Land.
- Zombies: Art, Aussehen, Größe, Leben und Angriffsbewegung wie beim Host. 24 Zombies ohne Abweichung verglichen. Vorher würfelte der Gast eine eigene Art, Kriechende steckten im Boden.
- Leichen aus der Ferne liegen beim Gast an derselben Stelle (unter 1 m Unterschied).
- Gewehr: Haltung stimmt, die Wandprüfung gilt wieder. Beim Gast galt vorher das eigene Gewehr als Wand.
- Wetter: Der Gast begann mit falschem Wetter (Schnee), jetzt mit dem des Hosts.
- Nicht geprüft: echter Freund über Steam, drei oder mehr Leute im Auto, Hupe und Licht, Schüsse des Gasts nach der letzten Änderung an der Wandprüfung, Ablegen von Waffen, Bosse, Türen.
- Bekannt: Rauch und Feuer eines beschädigten Autos fehlen beim Gast. Entdeckte Orte können auf den Karten abweichen.

## Nachtrag: Testversion 6 (30.12.2026)
Zwei unsichtbare Spiele auf einem PC, ohne echtes Steam und ohne Internetverzögerung.
- Fortschritt des Gasts (Inventar, Körperwerte, Level, Fähigkeiten, Aufwachort) liegt in der Welt des Hosts. Geprüft: Wiedereinstieg, Neustart der Welt, Laden eines Spielstands mitten im Spiel, Tod.
- Händler und Auftraggeber sprechen mit dem, der sie anspricht. Kaufen, verkaufen, Maus im Laden geprüft. Der Gast bekommt Hinweise zu neuen Aufträgen; die Aufträge selbst gehören der Welt.
- Bauen, Weiterbauen aus dem Stapel, Abbauen: Verbrauch und Rückgabe beim Gast. Umbenennen kann nur der Host, volle Kisten muss der Gast vorher leeren.
- Schlafen: einer genügt, die Nacht ist für beide vorbei. Aufwachort je Spieler.
- Tod des Hosts: Sein „Respawn“ entfernte alle Figuren, der Gast verlor sein Inventar. Jetzt betrifft er nur den Host. Auch beide zugleich tot geprüft.
- F9: Loot auf der Karte (rot Waffen und Militär, grün Medizin, gelb übrige Behälter, weiß am Boden), die 300 nächsten, durchsuchte fehlen. Probe: `tools/lua/loot.lua`.
- Nicht geprüft: Sperre der Schnellspeichertaste F5 beim Gast mit echtem Tastendruck (Speichern beim Gast stürzt ab), F9 als echter Tastendruck, Rückfrage bei wirklich gefüllter Kiste, Umsetzen gebauter Dinge und Schlafsäcke der Welt beim Gast, Kennung über echtes Steam, Marken der Aufträge auf der Karte, Internetverzögerung.
- Bekannt: Schnellleiste des Gasts wird nicht wiederhergestellt. Entdeckte Orte des Gasts werden nicht gespeichert und geben nach jedem Beitritt erneut Punkte.

## Nachtrag: Testversion 7 (30.12.2026)
- Todesbildschirm: „Respawn where you died“ für Host und Gast, dort liegt die Beute. Beide geprüft, der Aufwachort am Bett bleibt.
- Zerreißen, Leergut, Flaschen füllen, Beutekisten und Reparieren wirkten beim Gast nur auf seinem Rechner. Jetzt macht es der Host (`craft.lua`). Geprüft: Zerreißen (einzeln und auf Stapel) und Haltbarkeit eines Messers.
- Gegenstände, die der Host nicht kennt, verschwinden beim Gast nach wenigen Sekunden bei offenem Inventar. Geprüft.
- Nicht geprüft: Beutekisten, Flaschen, Werkbänke (Rezepte setzt jetzt auch der Host), volles Inventar, echtes Steam.

## Nachtrag: Testversion 8 (30.12.2026)
- Unter der Karte gelandet: Der laufende Stand der Gäste lag im Ordner `SaveGames/KoopGast`. Das Spiel hielt ihn für eine Welt und bot ihn an; wer ihn lud, fiel bei 0/0 durch die Karte und der Gast hatte nichts. Nachgestellt. Jetzt einzelne Dateien `KoopGast_<Kennung>.sav`, KoopTunnel entfernt den alten Ordner beim Start nach der Sicherung.
- Koop-Menü: „Delete“ an der gewählten Welt mit Rückfrage. Löscht auch Fähigkeiten, Aufgaben und den Stand der Gäste. Sicherung ist nur die vom letzten Koop-Start.
- Der Stand der Gäste kommt nur beim Speichern des Hosts in die Welt. Das automatische Speichern des Spiels ist ab Werk aus.
- Geprüft: Löschen und Abbrechen, Speichern und Neuladen mit gleichem Inventar des Gasts (63 Einträge).

## Nachtrag: Testversion 9 (30.12.2026)
- Gast tot, Host wacht neu auf: Seit Version 7 liegen zwei Knöpfe im alten Spielknopf. Ein Klick in die Lücke oder daneben traf den alten, der entfernt alle Figuren und erzeugt immer die des Hosts neu. Nachgestellt. Der alte Knopf ist jetzt stumm. Beim Host derselbe Fehler, ebenfalls behoben.
- Geprüft mit Klick daneben: Gast tot, Host tot, beide tot. Der Fehler sitzt beim Toten, beide brauchen die neue Version.
