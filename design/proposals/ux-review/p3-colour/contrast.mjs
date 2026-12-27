// P3: WCAG 2.x contrast for the token change set and the chip pairs. Writes contrast.txt next to it.
//   node design/proposals/ux-review/p3-colour/contrast.mjs
import { writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const lum = (h) => {
  const [r, g, b] = h.slice(1, 7).match(/../g).map((x) => parseInt(x, 16) / 255).map((v) => (v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4));
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
};
// Alpha (#RRGGBBAA) is composited over `under` first.
const flat = (h, under) => {
  if (h.length < 9) return h;
  const a = parseInt(h.slice(7, 9), 16) / 255;
  return '#' + [1, 3, 5].map((i) => Math.round(parseInt(h.slice(i, i + 2), 16) * a + parseInt(under.slice(i, i + 2), 16) * (1 - a)).toString(16).padStart(2, '0')).join('');
};
const cr = (a, b) => { const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p); return (x + 0.05) / (y + 0.05); };
const f = (n) => n.toFixed(2);

// self-check
console.assert(f(cr('#000000', '#FFFFFF')) === '21.00' && f(cr('#777777', '#FFFFFF')) === '4.48', 'contrast formula');

const out = [];
const row = (...c) => out.push('| ' + c.join(' | ') + ' |');

out.push('## 1 Token-Änderungen (Kontrast gegen Karte / Seite)', '');
row('Plattform', 'Token', 'Modus', 'alt', 'neu', 'alt vs Karte', 'neu vs Karte', 'alt vs Seite', 'neu vs Seite');
row('---', '---', '---', '---', '---', '---', '---', '---', '---');
const IOS = { light: { surface: '#FFFFFF', bg: '#F5F4F1' }, dark: { surface: '#1C1F23', bg: '#121417' } };
const changes = [
  ['iOS', 'fieldBorder (neu; heute `border`)', { light: ['#E2E0DB', '#8E8A82'], dark: ['#2A2E33', '#6B7178'] }],
  ['iOS', 'off (Schalter aus)', { light: ['#D6D4CF', '#8E8A82'], dark: ['#3A3F45', '#6B7178'] }],
];
for (const [p, tok, v] of changes) for (const m of ['light', 'dark']) {
  const [o, n] = v[m], { surface, bg } = IOS[m];
  row(p, tok, m === 'light' ? 'hell' : 'dunkel', o, n, f(cr(o, surface)), f(cr(n, surface)), f(cr(o, bg)), f(cr(n, bg)));
}
// Off switch: also the white thumb against the track.
for (const m of ['light', 'dark']) {
  const [o, n] = changes[1][2][m];
  out.push(`- iOS off ${m}: weißer Knopf auf Spur alt ${f(cr('#FFFFFF', o))}, neu ${f(cr('#FFFFFF', n))}`);
}
// Tab bar: worst case = text #17191C / #F2F2F0 shining through 5 %.
for (const [m, bar, under] of [['light', '#FFFFFFF2', '#17191C'], ['dark', '#17191CF2', '#F2F2F0']]) {
  const c = flat(bar, under);
  out.push(`- iOS bar ${m}: ${bar} über Text ${under} ergibt ${c} (Abweichung zur Fläche ${f(cr(c, bar.slice(0, 7)))}:1) → neu ${bar.slice(0, 7)} deckend`);
}
const AND = { light: { surface: '#F7ECE6', bg: '#FFF8F5', high: '#F1E6DF' }, dark: { surface: '#231F1B', bg: '#16130F', high: '#2E2925' } };
for (const m of ['light', 'dark']) {
  const o = m === 'light' ? '#85736A' : '#A08D83';
  out.push(`- Android outline ${m} (Felder, Schalter-Rand) ${o}: Karte ${f(cr(o, AND[m].surface))}, Seite ${f(cr(o, AND[m].bg))}, high ${f(cr(o, AND[m].high))} → keine Änderung nötig`);
  const t = m === 'light' ? '#F2E3DA' : '#38302B';
  out.push(`- Android offTrack ${m} ${t}: Seite ${f(cr(t, AND[m].bg))} (Fläche allein zu schwach, der 2-dp-Rand in outline trägt die Grenze)`);
}

out.push('', '## 2 Farbe gegen Farbe (warum die Regel Icon + Wort braucht)', '');
for (const [n, a, b] of [['accent vs danger hell', '#C2410C', '#B91C1C'], ['accent vs danger dunkel', '#FB923C', '#F87171'], ['done vs accent hell', '#15803D', '#C2410C'], ['done vs accent dunkel', '#22A355', '#FB923C'], ['Android primary vs error hell', '#9C4300', '#BA1A1A'], ['Android done vs primary hell', '#2E7D32', '#9C4300']])
  out.push(`- ${n}: ${f(cr(a, b))}:1`);
// Two colours that each reach 4.5:1 on white have L <= 0.183; 3:1 between them needs the darker at L <= (0.183+0.05)/3-0.05.
const lmax = 1.05 / 4.5 - 0.05;
out.push(`- Beide ≥ 4,5:1 auf Weiß heißt L ≤ ${lmax.toFixed(3)}; 3:1 untereinander verlangt dann die dunklere bei L ≤ ${((lmax + 0.05) / 3 - 0.05).toFixed(3)} (fast schwarz). Farbtöne allein können Rollen also nicht trennen.`);

out.push('', '## 3 Status-Chips (Schrift auf Chip-Fläche, Chip-Fläche gegen Karte)', '');
row('Chip', 'Plattform', 'Modus', 'Fläche', 'Schrift', 'Schrift/Fläche', 'Fläche/Karte');
row('---', '---', '---', '---', '---', '---', '---');
const chips = {
  iOS: {
    light: { card: '#FFFFFF', Erledigt: ['#E3F4E8', '#166534'], 'Läuft': ['#E3EBFC', '#1E40AF'], Geplant: ['#E6E4DF', '#17191C'], Optional: ['#FFFFFF', '#5C6168'], Eigenleistung: ['#EEEAFB', '#5B21B6'], 'Überfällig': ['#FDE7E7', '#991B1B'] },
    dark: { card: '#1C1F23', Erledigt: ['#16301F', '#86EFAC'], 'Läuft': ['#1A2740', '#93C5FD'], Geplant: ['#33383E', '#F2F2F0'], Optional: ['#1C1F23', '#A3A8AE'], Eigenleistung: ['#2B2440', '#C4B5FD'], 'Überfällig': ['#3B1717', '#FCA5A5'] },
  },
  Android: {
    light: { card: '#FFF8F5', Erledigt: ['#D7F5D3', '#14501C'], 'Läuft': ['#DCE6FF', '#163C7A'], Geplant: ['#F0E6E0', '#52443C'], Optional: ['#FFF8F5', '#52443C'], Eigenleistung: ['#EBE1FF', '#3D2A73'], 'Überfällig': ['#FFDAD6', '#410002'] },
    dark: { card: '#16130F', Erledigt: ['#1F3A22', '#A6F0A6'], 'Läuft': ['#1E3150', '#C7DBFF'], Geplant: ['#2E2823', '#D7C3B8'], Optional: ['#16130F', '#D7C3B8'], Eigenleistung: ['#33294A', '#DCCBFF'], 'Überfällig': ['#5C1B16', '#FFDAD6'] },
  },
};
let minText = 99;
for (const [p, modes] of Object.entries(chips)) for (const [m, set] of Object.entries(modes)) for (const [k, v] of Object.entries(set)) {
  if (k === 'card') continue;
  const t = cr(v[1], v[0]); minText = Math.min(minText, t);
  row(k, p, m === 'light' ? 'hell' : 'dunkel', v[0], v[1], f(t), f(cr(v[0], set.card)));
}
console.assert(minText >= 4.5, 'chip text below 4.5:1');
out.push('', `Kleinster Schriftkontrast aller Chips: ${f(minText)}:1 (Ziel 4,5:1). Die Fläche gegen die Karte bleibt bewusst schwach: Grenze = Wort + Icon, nicht die Fläche (Optional: gestrichelter Rand in fieldBorder/outline).`);

const txt = out.join('\n') + '\n';
writeFileSync(join(dirname(fileURLToPath(import.meta.url)), 'contrast.txt'), txt);
process.stdout.write(txt);
