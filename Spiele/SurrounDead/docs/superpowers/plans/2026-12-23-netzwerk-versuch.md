# Netzwerk-Versuch (Weg A) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Klären, ob zwei SurrounDead-Spiele über Unreals eigenes Netzwerk in dieselbe Welt kommen und sich bewegen sehen.

**Architecture:** Ein kleiner Lua-Mod (`CoopProbe`) startet in UE4SS, führt Host- oder Gastbefehle aus und schreibt jede Sekunde den Netzwerkzustand als JSON-Zeile ins Log. Ein Node-Skript wertet beide Logs aus und fällt das Urteil. Der Versuch ist Wegwerfcode; Stufe 1 bekommt je nach Ergebnis einen eigenen Plan.

**Tech Stack:** UE4SS v4.0.0 (Lua), PowerShell 5.1, Node (`node:test`, keine Pakete)

**Spec:** `docs/superpowers/specs/2026-12-23-surrounddead-koop-design.md`

## Global Constraints
- Spielordner: `E:\SteamLibrary\steamapps\common\SurrounDead\SurrounDead\Binaries\Win64` (unten `WIN64`).
- Nur Dateien hinzufügen, keine Spieldatei überschreiben. `uninstall.ps1` stellt den Ausgangszustand her.
- UE4SS nur aus `https://github.com/UE4SS-RE/RE-UE4SS/releases/download/v4.0.0/UE4SS_v4.0.0.zip` (8,8 MB), SHA-256 `251ad0d1381a241750e036f5918cbf2b5d7ec58ebc608cb2dd09d459d0c81e45`.
- Kein Code aus SurrounSync oder SDO.
- Virenschutz und Firewall nicht verändern. Fragt Windows nach einer Freigabe, entscheidet der Nutzer.
- Vor jedem Spielstart `%LOCALAPPDATA%\SurrounDead\Saved` sichern, falls vorhanden.

## Review Focus
1. Der Gast verbindet sich und fliegt nach Sekunden raus: darf nicht als Erfolg zählen.
2. Beide sind verbunden, aber die fremde Figur steht still: kein Erfolg.
3. Das Spiel stürzt ab und die letzte Logzeile ist abgeschnitten: Auswertung läuft weiter.
4. Ein Log ist leer, weil der Mod nicht geladen hat: Ergebnis `invalid`, nicht `fail`.
5. Beide Spiele laufen als Host, jeder in seiner eigenen Welt: Ergebnis `invalid`.

(1 bis 5 sind in Task 1 getestet.)

## Dateien
- `tools/judge.mjs`, `tools/judge.test.mjs`: Auswertung
- `probe/CoopProbe/Scripts/main.lua`: Mod
- `tools/install.ps1`, `tools/uninstall.ps1`, `tools/launch.ps1`: Einrichten, Entfernen, Starten
- `docs/ergebnis-weg-a.md`: Ergebnis

---

### Task 1: Auswertung der Logs

**Interfaces:**
- Produces: `judge(hostText: string, guestText: string) -> { verdict: 'pass'|'fail'|'invalid', reason: string }` und `node tools/judge.mjs <hostlog> <gastlog>`.
- Logzeile: `{"t":12,"role":"host"|"guest","netDriver":true,"players":2,"remote":[x,y,z]|null}`. `t` = Sekunden seit Modstart, `players` = Länge von `GameState.PlayerArray`, `remote` = Position der fremden Figur.

**Regeln:** Unlesbare Zeilen überspringen. `invalid`, wenn ein Log keine gültige Zeile hat oder die Rollen nicht genau `host` und `guest` sind. `pass`, wenn **beide** Logs eine ununterbrochene Strecke von mindestens 180 s mit `players >= 2` und `remote != null` haben, die bis zur letzten Zeile reicht, und sich `remote` darin um mindestens 300 Einheiten bewegt. Sonst `fail`.

- [ ] **Step 1:** `git init`, dann Tests schreiben:

```js
import test from 'node:test';
import assert from 'node:assert/strict';
import { judge } from './judge.mjs';
const log = (role, n, f = () => ({})) => Array.from({ length: n }, (_, t) =>
  JSON.stringify({ t, role, netDriver: true, players: 2, remote: [t * 10, 0, 0], ...f(t) })).join('\n');
const v = (a, b) => judge(a, b).verdict;
test('stabil und bewegt', () => assert.equal(v(log('host', 200), log('guest', 200)), 'pass'));
test('zu kurz', () => assert.equal(v(log('host', 60), log('guest', 60)), 'fail'));
test('Gast fliegt raus', () => assert.equal(v(log('host', 300, t => t > 200 ? { players: 1, remote: null } : {}), log('guest', 200)), 'fail'));
test('fremde Figur steht still', () => assert.equal(v(log('host', 200, () => ({ remote: [0, 0, 0] })), log('guest', 200)), 'fail'));
test('letzte Zeile abgeschnitten', () => assert.equal(v(log('host', 200) + '\n{"t":2', log('guest', 200)), 'pass'));
test('leeres Log', () => assert.equal(v('', log('guest', 200)), 'invalid'));
test('zwei Hosts', () => assert.equal(v(log('host', 200), log('host', 200)), 'invalid'));
```

- [ ] **Step 2:** `node --test tools/judge.test.mjs` → schlägt fehl, `judge.mjs` fehlt.
- [ ] **Step 3:** `judge` samt Befehlszeilenaufruf in `tools/judge.mjs` schreiben.
- [ ] **Step 4:** `node --test tools/judge.test.mjs` → 7 bestanden.
- [ ] **Step 5:** Commit `feat: judge probe logs`.

### Task 2: UE4SS einrichten und Mod laden

**Interfaces:**
- Consumes: Logformat aus Task 1.
- Produces: `CoopProbe`, gesteuert über die Umgebungsvariablen `COOP_ROLE` (`host`|`guest`), `COOP_LOG` (Dateipfad), `COOP_ADDR` (Standard `127.0.0.1`).

- [ ] **Step 1:** `install.ps1`: Zip laden, SHA-256 prüfen und bei Abweichung abbrechen; abbrechen, wenn `WIN64\dwmapi.dll` oder `WIN64\ue4ss` schon existiert; entpacken; `probe\CoopProbe` nach `WIN64\ue4ss\Mods\` kopieren, mit leerer `enabled.txt`. `uninstall.ps1` entfernt genau die hinzugefügten Dateien.
- [ ] **Step 2:** `main.lua`: jede Sekunde im Spielthread (`ExecuteInGameThread`) eine Logzeile schreiben; fehlende oder ungültige Objekte ergeben `players: 0`, `remote: null`. Beim ersten Mal zusätzlich vollen Weltnamen, Klasse von Controller und Figur ins UE4SS-Log.
- [ ] **Step 3:** `launch.ps1 -Role host|guest -Log <pfad>`: Spielstände sichern, Umgebungsvariablen setzen, `SurrounDead-Win64-Shipping.exe` starten.
- [ ] **Step 4:** Spiel starten, neue Welt laden. Erwartet: UE4SS-Log nennt Unreal 5.6 und die Figur `BP_PlayerCharacter…`, das Probe-Log wächst.
- [ ] **Step 5:** `uninstall.ps1` ausführen: `WIN64` enthält wieder nur die ursprünglichen Dateien. Danach neu installieren. Commit.

### Task 3: Zwei Spiele auf einem PC

- [ ] **Step 1:** `launch.ps1` um getrennte Benutzerordner erweitern (`-userdir=<ordner>`), Fenstermodus und niedrige Auflösung.
- [ ] **Step 2:** Beide Spiele starten. Erwartet: beide laufen gleichzeitig, und jedes schreibt nur in seinen eigenen Ordner.
- [ ] **Step 3:** Klappt das nicht, Task 4 mit einem zweiten PC (Freund, eigenes Spiel) im selben Netz durchführen und `COOP_ADDR` setzen. Commit.

### Task 4: Hosten und beitreten

- [ ] **Step 1:** Host: Welt normal laden, dann über `KismetSystemLibrary:ExecuteConsoleCommand` `open <Weltname aus Task 2>?listen`. Erwartet: `netDriver: true`.
- [ ] **Step 2:** Wird kein oder ein Steam-Netzwerktreiber geladen, in der `Engine.ini` der beiden Testordner `GameNetDriver` auf `/Script/OnlineSubsystemUtils.IpNetDriver` stellen und wiederholen.
- [ ] **Step 3:** Gast: `open <COOP_ADDR>`. Erwartet: Host meldet `players: 2`.
- [ ] **Step 4:** Hat der Gast keine Figur, erzeugt der Host eine von der Klasse seiner eigenen Figur neben sich und ruft `Possess` mit dem Controller des Gastes auf.
- [ ] **Step 5:** Beide Figuren mindestens 180 s bewegen, dann `node tools/judge.mjs host.log gast.log`. Commit.

### Task 5: Entscheidung

- [ ] **Step 1:** `docs/ergebnis-weg-a.md`: Urteil, Screenshot beider Fenster, was sichtbar übertragen wird (Bewegung, Ducken, Kleidung, Waffe) und was nicht, Abstürze mit Logauszug.
- [ ] **Step 2:** `pass` → Plan für Stufe 1 auf Weg A. `fail` nach höchstens drei verschiedenen Lösungsversuchen in Task 4 → Plan für Stufe 1 auf Weg B. `invalid` → Aufbau reparieren und wiederholen.
