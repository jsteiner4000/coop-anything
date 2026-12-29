# Ergebnis Weg A: bestanden

Stand 2026-12-23, SurrounDead Build 26730515, UE4SS v4.0.0, zwei Spiele auf einem PC, beide mit `-nosteam`.

`node tools/judge.mjs docs/pass-host.log docs/pass-guest.log` → `pass` (243 s am Stück, beide in Bewegung).

![Sicht des Gastes](versuch-gast.png)
![Sicht des Hosts](versuch-host.png)

## Funktioniert
- Listen-Server über `OpenLevel(PersistentLevel, "listen")` mit `IpNetDriver`, Beitritt über `OpenLevel("127.0.0.1")`.
- Bewegung in beide Richtungen.
- Gegner: gleiche Arten und Anzahl auf beiden Seiten, beim Gast als Kopien (`role=1`). Kampf ist nicht getestet.
- Hemd und Hose des Hosts beim Gast, nach Aufruf von `MC_AttachClothing`.

## Braucht Arbeit
- Der Gast bekommt keine Figur: Host muss sie erzeugen und mit `Possess` übergeben, die lokale Figur des Gastes muss weg.
- Kleidungsmodelle kommen bei späterem Beitritt nicht von selbst an, nur die Angaben `Clothing…Equipped?`. Schuhe fehlten auch nach dem Aufruf (Ursache offen, evtl. Modell beim Gast nicht geladen).
- Der Gast hat keine eigene Ausrüstung. Haare sind nicht geprüft.
- "PRESS ANY KEY" bleibt stehen, weil der Test das Menü umgeht.
- Mit Steam entsteht kein Netzwerktreiber (IpNetDriver und SteamSockets, mit `listen`, `bIsLanMatch`, `bUseIPSockets`). Für Freunde: lokaler UDP-Tunnel über Steam, siehe coop-anything `playbook/networking-steam-spacewar.md`.

## Instabilität
- 1. Lauf: Verbindung nach ca. 60 s weg, beide Spiele liefen weiter. **Ursache unbekannt**, danach nicht wieder aufgetreten.
- 2. Lauf: Gast stürzte in UE4SS ab. Seit die Schleifen im Spielthread laufen (`LoopInGameThreadWithDelay`), nicht wieder aufgetreten. Kurz darauf stürzte der Host in D3D12 ab, Ursache unbekannt.
- 3. Lauf: über 5 Minuten stabil.

## Entscheidung
Stufe 1 auf Weg A.
