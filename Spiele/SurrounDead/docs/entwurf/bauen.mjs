// Bettet die Spielbilder in die Vorlage ein: node docs/entwurf/bauen.mjs
import { readFileSync as r, writeFileSync } from 'node:fs';
let s = r('docs/entwurf/vorlage.html', 'utf8');
for (const n of ['MENU', 'PLATE', 'GAME']) s = s.replaceAll(new RegExp(`(?<=src="|url\\()${n}`, 'g'), 'data:image/jpeg;base64,' + r(`logs/crop-${n.toLowerCase()}.jpg`).toString('base64'));
writeFileSync('docs/entwurf/koop-menue.html', s);
