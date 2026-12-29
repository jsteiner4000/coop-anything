# Ergebnis Stufe 1 (23.12.2026)

Zwei Spiele auf einem PC, verbunden durch den Tunnel (UDP statt Steam).

| Prüfung | Ergebnis |
|---|---|
| Beitritt vor und nach dem Laden der Welt | je 2 Figuren |
| Dreimal raus und wieder rein | immer 2 Figuren |
| Kleidung und Messer auf beiden Seiten | gleich, auch nach Ziehen, Wegstecken, Hemdwechsel |
| Host hart beendet | Gast nach 18 s im Hauptmenü |
| Paket: Hosten/Beitreten mit echtem Steam | startet, Tunnel meldet `waiting`, räumt sich auf |
| Spielstand des Gastes (künstlicher Ordner) | unverändert, der des Hosts wurde gesichert |
| Dauertest | 165 s fehlerfrei, vom Nutzer abgebrochen (geplant: 3 x 600 s) |

**Abweichung:** Das Spiel speichert beim Gast trotz `AllowSaving? = false`. Er spielt deshalb mit einer Kopie (`-userdir`), `saves.lua` entfällt.

**Offen:** Übertragung über Steam zwischen zwei Konten; Host lädt über das Spielmenü statt per Testbefehl; Rucksack, Weste, Schusswaffen, Haare; Kampf, Beute, Türen, Autos.
