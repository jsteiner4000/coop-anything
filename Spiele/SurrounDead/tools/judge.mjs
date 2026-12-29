import { readFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';

const parse = text => text.split('\n').flatMap(line => {
  try { const r = JSON.parse(line); return r && typeof r.t === 'number' ? [r] : []; } catch { return []; }
});

function check(rows, minSeconds) {
  const lastBad = rows.findLastIndex(r => !(r.players >= 2 && r.remote));
  const run = rows.slice(lastBad + 1);
  const seconds = run.length ? run.at(-1).t - run[0].t : 0;
  if (seconds < minSeconds) return `nur ${seconds} s am Stück verbunden`;
  if (run.some(r => r.pawns > r.players)) return 'Doppelgänger: mehr Figuren als Spieler';
  const span = [0, 1, 2].map(i => {
    const c = run.map(r => r.remote[i]);
    return Math.max(...c) - Math.min(...c);
  });
  const moved = Math.hypot(...span);
  return moved < 300 ? `fremde Figur bewegt sich nur ${Math.round(moved)} Einheiten` : null;
}

// Vergleicht je Sekunde, was der Besitzer trägt und was der andere sieht.
function looks(owner, viewer) {
  const seen = new Map(viewer.filter(r => r.other).map(r => [r.w, r.other]));
  const since = {};
  for (const r of owner) {
    if (!r.own || !seen.has(r.w)) continue;
    const other = new Set(seen.get(r.w).split(';'));
    const wrong = new Set(r.own.split(';').filter(p => !other.has(p)).map(p => p.split('=')[0]));
    for (const p of Object.keys(since)) if (!wrong.has(p)) delete since[p];
    for (const p of wrong) if (r.w - (since[p] ??= r.w) > 5) return p;
  }
  return null;
}

export function judge(hostText, guestText, minSeconds = 180) {
  const logs = { host: parse(hostText), guest: parse(guestText) };
  for (const [role, rows] of Object.entries(logs)) {
    if (!rows.length) return { verdict: 'invalid', reason: `${role}: keine gültige Logzeile` };
    if (rows.some(r => r.role !== role)) return { verdict: 'invalid', reason: `${role}: falsche Rolle im Log` };
  }
  for (const [role, rows] of Object.entries(logs)) {
    const problem = check(rows, minSeconds);
    if (problem) return { verdict: 'fail', reason: `${role}: ${problem}` };
  }
  for (const [a, b] of [['host', 'guest'], ['guest', 'host']]) {
    const part = looks(logs[a], logs[b]);
    if (part) return { verdict: 'fail', reason: `${b} sieht bei ${a} falsch: ${part}` };
  }
  return { verdict: 'pass', reason: `beide sehen sich mindestens ${minSeconds} s und bewegen sich` };
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  console.log(judge(readFileSync(process.argv[2], 'utf8'), readFileSync(process.argv[3], 'utf8'), Number(process.argv[4] ?? 180)));
}
