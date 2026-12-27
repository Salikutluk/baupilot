// P3 (review items 9 + 20): builds the after-proposals as copies of the frozen prototypes with
// only colour/chip/button changes. Every replacement must hit, otherwise the script fails.
//   node design/proposals/ux-review/p3-colour/make.mjs
import { readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const HERE = dirname(fileURLToPath(import.meta.url));
const PROTO = resolve(HERE, '../../../prototype');

// One icon per status (24-er viewBox, stroke). Same set in P3Chips.dc.html.
const IC = {
  done: 'M5 12l5 5 9-10',
  run: 'M8 5v14l11-7z',
  plan: 'M8 2v4M16 2v4M3 9h18M5 4h14a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2z',
  optional: 'M12 7v10M7 12h10',
  self: 'M20 21a8 8 0 0 0-16 0M12 13a5 5 0 1 0 0-10 5 5 0 0 0 0 10z',
  late: 'M12 8v5M12 16h0.01M10.3 3.9L1.8 18a2 2 0 0 0 1.7 3h17a2 2 0 0 0 1.7-3L13.7 3.9a2 2 0 0 0-3.4 0z',
  due: 'M12 7v5l3 2M12 22a10 10 0 1 0 0-20a10 10 0 0 0 0 20z',
};
const icons = `const IC = ${JSON.stringify(IC)};`;

// New/changed token values (see NOTES.md, Tabelle 1).
const IOS = {
  dark: { field: '#6B7178', pSoft: '#2B2440', pFg: '#C4B5FD', iSoft: '#1A2740', iFg: '#93C5FD', open: '#33383E' },
  light: { field: '#8E8A82', pSoft: '#EEEAFB', pFg: '#5B21B6', iSoft: '#E3EBFC', iFg: '#1E40AF', open: '#E6E4DF' },
};
const AND = {
  dark: { done: '#7FD889', plBg: '#33294A', plFg: '#DCCBFF', infoBg: '#1E3150', infoFg: '#C7DBFF', surfaceContainerHigh: '#2E2925' },
  light: { done: '#2E7D32', plBg: '#EBE1FF', plFg: '#3D2A73', infoBg: '#DCE6FF', infoFg: '#163C7A', surfaceContainerHigh: '#F1E6DF' },
};

function rep(src, from, to, all = false) {
  if (!src.includes(from)) throw new Error(`not found: ${from.slice(0, 90)}`);
  return all ? src.split(from).join(to) : src.replace(from, to);
}
// Adds missing tokens after `const t = d ? {…} : {…};` (a screen's own value always wins).
function addT(src, { dark, light }) {
  const m = /const t = d[\s\S]*?\};\n/.exec(src);
  if (!m) throw new Error('no t');
  const ins = `    for (const [k, v] of Object.entries(d ? ${JSON.stringify(dark)} : ${JSON.stringify(light)})) if (!(k in t)) t[k] = v;\n    ${icons}\n`;
  return src.slice(0, m.index + m[0].length) + ins + src.slice(m.index + m[0].length);
}
// Opaque iOS bars (token `bar`), plus `off` at >= 3:1.
const iosCore = (s) => s.split("'#FFFFFFF2'").join("'#FFFFFF'").split("'#17191CF2'").join("'#17191C'")
  .split("off: '#D6D4CF'").join("off: '#8E8A82'").split("off: '#3A3F45'").join("off: '#6B7178'");

const ICON_SVG = (v) => `<svg aria-hidden="true" width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"><path d="{{${v}}}"></path></svg>`;

const jobs = {
  IosAusgabe: (s) => rep(addT(iosCore(s), IOS), 'border-radius: 12px; border: 1px solid {{t.border}}', 'border-radius: 12px; border: 1px solid {{t.field}}', true),

  AndAusgabe: (s) => s, // Android-Felder haben schon `outline` (3,68–4,29:1): keine Änderung.

  IosZeitplan: (s) => {
    s = addT(iosCore(s), IOS);
    s = rep(s, '<span style="padding: 4px 8px; border-radius: 7px; box-shadow: inset 0 0 0 1px {{r.ring}}; background: {{r.chipBg}}; color: {{r.chipFg}}; font-size: 12px; font-weight: 600; flex-shrink: 0">{{r.status}}</span>',
      `<span style="display: flex; align-items: center; gap: 4px; height: 24px; box-sizing: border-box; padding: 0 8px; border-radius: 7px; border: {{r.ring}}; background: {{r.chipBg}}; color: {{r.chipFg}}; font-size: 12px; font-weight: 600; flex-shrink: 0">${ICON_SVG('r.icon')}{{r.status}}</span>`);
    s = rep(s, 'border-radius: 6px; background: {{t.accent}}"></span>', 'border-radius: 6px; background: {{t.iFg}}"></span>');
    s = rep(s, `done: ['Erledigt', t.oSoft, t.oFg, 'transparent'], run: ['Läuft', 'transparent', t.aFg, t.accent],
      self: ['Eigenleistung', t.iSoft, t.iFg, 'transparent'], plan: ['Geplant', t.open, t.text, 'transparent']`,
    `done: ['Erledigt', t.oSoft, t.oFg, '0', IC.done], run: ['Läuft', t.iSoft, t.iFg, '0', IC.run],
      self: ['Eigenleistung', t.pSoft, t.pFg, '0', IC.self], plan: ['Geplant', t.open, t.text, '0', IC.plan]`);
    s = rep(s, 'ring: CHIP[k][3],', 'ring: CHIP[k][3], icon: CHIP[k][4],');
    return rep(s, "bg: k === 'run' ? t.aSoft : 'transparent'", "bg: 'transparent'");
  },

  AndZeitplan: (s) => {
    s = addT(s, AND);
    s = rep(s, '<span style="height: 24px; padding: 0 8px; box-sizing: border-box; border-radius: 6px; border: {{r.chipBorder}}; background: {{r.chipBg}}; color: {{r.chipFg}}; font-size: 12px; font-weight: 500; display: flex; align-items: center">{{r.status}}</span>',
      `<span style="height: 24px; padding: 0 8px; box-sizing: border-box; border-radius: 8px; border: {{r.chipBorder}}; background: {{r.chipBg}}; color: {{r.chipFg}}; font-size: 12px; font-weight: 500; display: flex; align-items: center; gap: 4px; flex-shrink: 0">${ICON_SVG('r.icon')}{{r.status}}</span>`);
    s = rep(s, 'border-radius: 6px; background: {{t.primary}}"></span>', 'border-radius: 6px; background: {{t.infoFg}}"></span>');
    s = rep(s, `done: ['Erledigt', t.okBg, t.okFg, '0'], run: ['Läuft', 'transparent', t.primary, '1px solid ' + t.outline],
      self: ['Eigenleistung', t.infoBg, t.infoFg, '0'], plan: ['Geplant', t.planBg, t.muted, '0']`,
    `done: ['Erledigt', t.okBg, t.okFg, '0', IC.done], run: ['Läuft', t.infoBg, t.infoFg, '0', IC.run],
      self: ['Eigenleistung', t.plBg, t.plFg, '0', IC.self], plan: ['Geplant', t.planBg, t.muted, '0', IC.plan]`);
    s = rep(s, 'chipBorder: CHIP[k][3],', 'chipBorder: CHIP[k][3], icon: CHIP[k][4],');
    return rep(s, "bg: k === 'run' ? t.secondaryContainer : 'transparent'", "bg: 'transparent'");
  },

  IosAbnMaengel: (s) => {
    s = addT(iosCore(s), IOS);
    s = rep(s, '<span style="font-size: 12px; font-weight: 700; padding: 4px 8px; border-radius: 7px; background: {{m.bg}}; color: {{m.fg}}">{{m.due}}</span>',
      `<span style="display: flex; align-items: center; gap: 4px; font-size: 12px; font-weight: 700; padding: 4px 8px; border-radius: 7px; background: {{m.bg}}; color: {{m.fg}}">${ICON_SVG('m.icon')}{{m.due}}</span>`);
    s = rep(s, 'border: 1px solid {{t.border}}; background: transparent; color: {{t.text}}; font: inherit; font-size: 13px; font-weight: 600">Erinnern',
      'border: 1px solid {{t.field}}; background: transparent; color: {{t.text}}; font: inherit; font-size: 13px; font-weight: 600">Erinnern');
    s = rep(s, 'border: 0; background: {{t.accent}}; color: {{t.onAccent}}; font: inherit; font-size: 13px; font-weight: 600">Als behoben markieren',
      'border: 1px solid {{t.field}}; background: transparent; color: {{t.text}}; font: inherit; font-size: 13px; font-weight: 600">Als behoben markieren');
    s = rep(s, "late: true, border: '1.5px solid ' + t.err };", "late: true, border: '1.5px solid ' + t.err, icon: IC.late };");
    s = rep(s, "late: false, border: '0' };\n    const later", "late: false, border: '0', icon: IC.due };\n    const later");
    return rep(s, "fg: t.muted, late: false, border: '0' };", "fg: t.muted, late: false, border: '0', icon: IC.due };");
  },

  AndAbnMaengel: (s) => {
    s = addT(s, AND);
    s = rep(s, '<span style="font-size: 12px; font-weight: 500; padding: 4px 8px; border-radius: 8px; background: {{m.bg}}; color: {{m.fg}}">{{m.due}}</span>',
      `<span style="display: flex; align-items: center; gap: 4px; font-size: 12px; font-weight: 500; padding: 4px 8px; border-radius: 8px; background: {{m.bg}}; color: {{m.fg}}">${ICON_SVG('m.icon')}{{m.due}}</span>`);
    s = rep(s, 'background: transparent; color: {{t.primary}}; font: inherit; font-size: 14px; font-weight: 500">Erinnern',
      'background: transparent; color: {{t.text}}; font: inherit; font-size: 14px; font-weight: 500">Erinnern');
    s = rep(s, 'border: 0; background: {{t.primary}}; color: {{t.onPrimary}}; font: inherit; font-size: 14px; font-weight: 500">Behoben prüfen',
      'border: 1px solid {{t.outline}}; background: transparent; color: {{t.text}}; font: inherit; font-size: 14px; font-weight: 500">Behoben prüfen');
    s = rep(s, 'late: true, border: t.err, cardBg: t.errCard };', 'late: true, border: t.err, cardBg: t.errCard, icon: IC.late };');
    s = rep(s, "border: t.outlineVariant, cardBg: 'transparent' };\n    const later", "border: t.outlineVariant, cardBg: 'transparent', icon: IC.due };\n    const later");
    return rep(s, "fg: t.muted, late: false, border: t.outlineVariant, cardBg: 'transparent' };", "fg: t.muted, late: false, border: t.outlineVariant, cardBg: 'transparent', icon: IC.due };");
  },

  IosKosten: (s) => {
    s = addT(iosCore(s), IOS);
    s = rep(s, "width: '29.3%', color: t.accent", "width: '29.3%', color: t.ok");
    s = rep(s, "width: '0.5%', color: t.oFg", "width: '0.5%', color: t.pFg");
    s = rep(s, 'font-size: 15px; font-weight: 600; color: {{t.ok}}">', 'font-size: 15px; font-weight: 600; color: {{t.text}}">');
    s = rep(s, "g.self ? [t.iSoft, t.iFg, 'Eigenleistung']", "g.self ? [t.pSoft, t.pFg, 'Eigenleistung']");
    return rep(s, 'g.down ? [t.oSoft, t.oFg, g.delta]', 'g.down ? [t.chip, t.muted, g.delta]');
  },

  AndKosten: (s) => {
    s = addT(s, AND);
    s = rep(s, "width: '29.3%', color: t.primary", "width: '29.3%', color: t.done");
    s = rep(s, "width: '4.7%', color: t.track", "width: '4.7%', color: t.infoFg");
    s = rep(s, "width: '0.5%', color: t.okFg", "width: '0.5%', color: t.plFg");
    s = rep(s, 'font-size: 14px; font-weight: 500; color: {{t.okFg}}">', 'font-size: 14px; font-weight: 500; color: {{t.text}}">');
    s = rep(s, "g.self ? [t.infoBg, t.infoFg, 'Eigenleistung']", "g.self ? [t.plBg, t.plFg, 'Eigenleistung']");
    s = rep(s, 'g.down ? [t.okBg, t.okFg, g.delta]', 'g.down ? [t.surfaceContainerHigh, t.muted, g.delta]');
    return rep(s, '</path></svg>\n    Ausgabe\n  </a>', '</path></svg>\n    Ausgabe hinzufügen\n  </a>');
  },

  IosGewerk: (s) => {
    s = addT(iosCore(s), IOS);
    s = rep(s, '<span style="font-size: 13px; font-weight: 600; padding: 6px 10px; border-radius: 8px; background: {{t.aSoft}}; color: {{t.aFg}}">Angebote einholen</span>',
      `<span style="display: flex; align-items: center; gap: 4px; font-size: 13px; font-weight: 600; padding: 6px 10px; border-radius: 8px; background: {{t.iSoft}}; color: {{t.iFg}}">${ICON_SVG('icRun')}Angebote einholen</span>`);
    s = rep(s, 'background: {{t.oSoft}}; color: {{t.oFg}}">Günstigstes', 'background: {{t.chip}}; color: {{t.text}}">Günstigstes');
    return rep(s, 'return {\n      t,', 'return {\n      t, icRun: IC.run,');
  },

  AndGewerk: (s) => {
    s = addT(s, AND);
    s = rep(s, 'border-radius: 8px; background: {{t.secondaryContainer}}; color: {{t.onSecondaryContainer}}; display: flex; align-items: center; font-size: 14px; font-weight: 500">Angebote einholen',
      `border-radius: 8px; background: {{t.infoBg}}; color: {{t.infoFg}}; display: flex; align-items: center; gap: 6px; font-size: 14px; font-weight: 500">${ICON_SVG('icRun')}Angebote einholen`);
    s = rep(s, 'font-size: 12px; font-weight: 500; color: {{t.okFg}}">Günstigstes', 'font-size: 12px; font-weight: 500; padding: 2px 8px; border-radius: 8px; background: {{t.surfaceContainerHigh}}; color: {{t.text}}">Günstigstes');
    s = rep(s, 'border: o.best ? t.okBorder : t.divider, bg: o.best ? t.okBg : \'transparent\'', "border: t.divider, bg: 'transparent'");
    s = rep(s, 'border-radius: 24px; border: 0; background: {{t.secondaryContainer}}; color: {{t.onSecondaryContainer}}; display: flex; align-items: center; justify-content: center; gap: 8px; padding: 0; font: inherit; font-size: 15px; font-weight: 500">\n      <svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21.4 11.1l-9.2 9.2a6 6 0 0 1-8.5-8.5l9.2-9.2a4 4 0 0 1 5.7 5.7l-9.2 9.2a2 2 0 0 1-2.8-2.8l8.5-8.5"></path></svg>',
      'border-radius: 24px; border: 0; background: transparent; color: {{t.primary}}; display: flex; align-items: center; justify-content: center; gap: 8px; padding: 0; font: inherit; font-size: 15px; font-weight: 500">\n      <svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"><path d="M12 5v14M5 12h14"></path></svg>');
    return rep(s, 'return {\n      t,', 'return {\n      t, icRun: IC.run,');
  },
};

for (const [name, fn] of Object.entries(jobs)) {
  const out = fn(readFileSync(join(PROTO, `${name}.dc.html`), 'utf8'));
  writeFileSync(join(HERE, `P3${name}.dc.html`), out.replace(/<title>(.*?)<\/title>/, '<title>$1 · Vorschlag P3</title>'));
  console.log(`P3${name}.dc.html`);
}
