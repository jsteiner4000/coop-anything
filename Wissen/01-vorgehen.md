# Vorgehen für ein neues Spiel

## Reihenfolge, die sich bewährt hat
1. **Prüfen, ob es geht.** Gibt es schon einen Koop-Mod? Welche Engine? Steckt Netzwerkcode im Spiel? Siehe `coop-anything/playbook_triage.md`, `playbook_engine-families.md` und die Notiz zum Spiel, falls vorhanden.
2. **Kurzer Entwurf**, vom Nutzer freigeben lassen: Ablauf für die Spieler, Stufen, was nicht dabei ist.
3. **Machbarkeitsversuch:** zwei Spiele auf einem PC, beide Figuren sichtbar, einige Minuten stabil. Vorher nichts anderes bauen.
4. **Stufe 1, sehen:** Beitreten, Bewegung, Kleidung, Waffe in der Hand.
5. **Koop-Menü im Spiel:** erst ein Bildentwurf zur Freigabe, dann bauen.
6. **Früher Test mit dem echten Freund.** Er fand sofort Zittern und gesperrte Waffen, beides war im Test auf einem PC nicht aufgefallen.
7. **Stufe 2 und 3:** Waffen, Treffer, Leichen, gemeinsamer Loot, getrennte Inventare.
8. **Stufe 4:** Türen, Autos, Bosse, Karte, mehr als zwei Spieler.

## Vorgaben
- Das Spiel sieht aus wie vorher, nur um Koop erweitert. Alles Neue ist hübsch und nutzt Schrift, Farben und Knöpfe des Spiels.
- Keine Testtexte in der fertigen Version.
- Eine gemeinsame Welt: Was einer nimmt, ist für den anderen weg. Jeder hat ein eigenes Inventar.
- Für den Freund so einfach wie möglich: ein Doppelklick zum Einrichten, danach normal über Steam starten.

## Regeln
- Spieldateien nie ändern oder weitergeben, nur eigene Dateien dazulegen. Entfernen muss restlos gehen.
- Spielstände vor jedem Koop-Start sichern. Der Spielstand des Gasts bleibt unberührt.
- Virenschutz und Firewall nicht anfassen. Fremde Programme nur von der offiziellen Adresse und mit Prüfsumme.
- Der Spielserver ist nur auf dem eigenen PC erreichbar (127.0.0.1), nach außen geht alles über Steam und nur zu Steam-Freunden.
- Keine Spiele mit Anti-Cheat oder Online-Modus gegen Fremde: Sperren drohen.
- Fremden Mod-Code nur mit passender Lizenz übernehmen. SurrounSync: alle Rechte vorbehalten. SDO: AGPL.
