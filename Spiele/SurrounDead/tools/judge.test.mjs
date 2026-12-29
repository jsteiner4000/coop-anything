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
const looks = (role, own, other) => log(role, 200, t => ({ w: 1000 + t, pawns: 2, own: own(t), other: other(t) }));
const same = () => 'Legs=a;Torso=b';
test('Doppelgänger', () => assert.match(judge(log('host', 200, () => ({ pawns: 3 })), log('guest', 200)).reason, /Doppelgänger/));
test('Mindestdauer', () => assert.equal(judge(log('host', 200), log('guest', 200), 600).verdict, 'fail'));
test('gleiches Aussehen', () => assert.equal(v(looks('host', same, same), looks('guest', same, same)), 'pass'));
test('kurz verschieden ist erlaubt', () => assert.equal(v(looks('host', t => t > 50 ? 'Legs=x;Torso=b' : same(), same), looks('guest', same, t => t > 54 ? 'Legs=x;Torso=b' : same())), 'pass'));
test('dauerhaft verschieden', () => {
  const r = judge(looks('host', same, same), looks('guest', same, () => 'Legs=;Torso=b'));
  assert.equal(r.verdict, 'fail'); assert.match(r.reason, /Legs/); assert.doesNotMatch(r.reason, /Torso/);
});
