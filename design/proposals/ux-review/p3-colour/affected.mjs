// P3: which reference images / app goldens would change with the P3 token + role set.
// Heuristic scan of the prototypes listed in design/screens.md (one row = one screen, light + dark).
//   node design/proposals/ux-review/p3-colour/affected.mjs
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '../../../..');
const rows = readFileSync(join(ROOT, 'design/screens.md'), 'utf8').split('\n')
  .map((l) => l.split('|').map((c) => c.trim()))
  .filter((c) => /^\d+$/.test(c[1] ?? '') && /prototype\//.test(c[3] ?? ''))
  .map((c) => ({ nr: +c[1], name: c[2], ios: c[3].replace('prototype/', ''), and: c[4].replace('prototype/', ''), ref: /reference\/\{ios,android\}\/(\w+)_/.exec(c[5])?.[1] }));

const tpl = (f) => {
  const p = join(ROOT, 'design/prototype', f);
  if (!existsSync(p)) return null;
  const s = readFileSync(p, 'utf8');
  return s.replace(/const t = d[\s\S]*?\};/, ''); // ignore the token table itself
};
const fieldLike = (s) => [...s.matchAll(/style="([^"]*)"/g)].some(([, st]) => /border: 1px solid \{\{t\.border\}\}/.test(st) && /(?:^|; )(?:min-)?height: (?:4[0-9]|5[0-6])px/.test(st));
const ROLE = /Läuft|Eigenleistung|'Geplant'|>Geplant<|Optional<|'Optional'|überfällig|Günstigst|Puffer|aSoft\}\}; color: \{\{t\.aFg|primaryContainer\}\}; color: \{\{t\.onPrimaryContainer\}\}[^>]*>[^<]{1,30}<\/span>|t\.oSoft, t\.oFg|t\.okBg, t\.okFg/;

const res = { ios: [], android: [] };
for (const r of rows) {
  const i = tpl(r.ios), a = tpl(r.and);
  if (i) {
    const why = [/\{\{t\.bar\}\}/.test(i) && 'bar', /t\.off\b|\{\{t\.off\}\}/.test(i) && 'off', fieldLike(i) && 'fieldBorder', ROLE.test(i) && 'Rollen'].filter(Boolean);
    res.ios.push({ ...r, why });
  }
  if (a) res.android.push({ ...r, why: [ROLE.test(a) && 'Rollen'].filter(Boolean) });
}
const goldens = { ios: 'ios/BaupilotTests/Snapshots/Goldens', android: 'android/app/src/test/goldens' };
for (const p of ['ios', 'android']) {
  const list = res[p], hit = list.filter((r) => r.why.length), tokenOnly = list.filter((r) => r.why.some((w) => w !== 'Rollen'));
  const g = new Set(readdirSync(join(ROOT, goldens[p])));
  const gHit = hit.filter((r) => g.has(`${r.ref}_light.png`)).length;
  console.log(`\n${p}: ${hit.length} von ${list.length} Screens betroffen → ${hit.length * 2} von ${list.length * 2} Referenzbildern (je ${hit.length} hell + ${hit.length} dunkel)`);
  if (p === 'ios') console.log(`  davon allein durch Tokens (bar/off/fieldBorder): ${tokenOnly.length} Screens`);
  console.log(`  App-Goldens der Screens: ${gHit * 2} (${goldens[p]})`);
  for (const w of ['bar', 'off', 'fieldBorder', 'Rollen']) { const n = list.filter((r) => r.why.includes(w)).length; if (n) console.log(`  ${w}: ${n}`); }
  console.log('  unverändert: ' + list.filter((r) => !r.why.length).map((r) => r.ref).join(', '));
}
