// jitter.mjs <datei> <ich 0|1>: Unruhe der Bewegung. Für sich selbst zählt die Kamera (das fertige Bild), für andere das Modell.
import fs from 'fs';
const me=+process.argv[3],[X,Y]=me?[8,9]:[4,5];
const rows=fs.readFileSync(process.argv[2],'utf8').trim().split('\n').map(l=>l.split(';').map(Number)).filter(r=>r[1]===me&&r[6]>150);
if(rows.length<60){console.log('ungültig: Figur ist kaum gelaufen');process.exit(1)}
const p=rows.slice(Math.floor(rows.length*.25),Math.floor(rows.length*.9)),a=p[0],b=p.at(-1),L=Math.hypot(b[X]-a[X],b[Y]-a[Y])||1,d=[(b[X]-a[X])/L,(b[Y]-a[Y])/L];
const s=p.slice(1).map((r,i)=>((r[X]-p[i][X])*d[0]+(r[Y]-p[i][Y])*d[1])/(r[0]-p[i][0])),m=s.reduce((x,y)=>x+y,0)/s.length,sd=Math.sqrt(s.reduce((x,y)=>x+(y-m)**2,0)/s.length);
console.log(`Tempo ${m.toFixed(0)} | Unruhe ${(100*sd/m).toFixed(0)}% | rückwärts ${s.filter(v=>v<-m*.05).length} | Aussetzer ${s.filter(v=>Math.abs(v)<m*.1).length} | Sprünge ${s.filter(v=>v>m*1.7).length} | Bilder ${s.length}`);
