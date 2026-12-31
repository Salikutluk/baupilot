// Multi-language support (docs/mehrsprachigkeit.md).
//
// German is the base language: its texts stay where they are (android/app/src/main/res/values/strings.xml and
// ios/Baupilot/Resources/Localizable.xcstrings). Every other language is one file, i18n/<lang>.json, that maps the
// German text to its translation, once for both apps. This script writes the platform files from it:
//   android/app/src/main/res/values-<lang>/strings.xml   (generated, never edit)
//   android/app/src/main/res/xml/locales_config.xml       (the languages the app offers, Android 13+ settings)
//   the <lang> entries of Localizable.xcstrings           (generated, the German entries are left as they are)
//
// Placeholders are written {1}, {2} … in i18n/<lang>.json, numbered like the arguments (Android %1$s, iOS argument order).
//
// Usage: scripts/i18n            write the platform files; add every German text without a translation as "" to each
//                                language file (so a translator only fills the empty values)
//        scripts/i18n --check    change nothing; fail if a translation is missing or empty, a placeholder does not
//                                match, or a platform file is not what the language files produce (CI)
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { parseArgs } from 'node:util';

const DEFAULT_ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
export const PATHS = {
  config: 'i18n/languages.json',
  language: (lang) => `i18n/${lang}.json`,
  androidBase: 'android/app/src/main/res/values/strings.xml',
  androidLang: (lang) => `android/app/src/main/res/values-${lang}/strings.xml`,
  androidLocales: 'android/app/src/main/res/xml/locales_config.xml',
  iosCatalogs: ['ios/Baupilot/Resources/Localizable.xcstrings', 'ios/Baupilot/Resources/InfoPlist.xcstrings'],
  contentSources: ['fixtures/baupilot.json', 'fixtures/n1-content.json', 'fixtures/project-checklists.json'],
  extraTexts: 'i18n/extra-texts.json',
  content: (lang) => `fixtures/content-${lang}.json`,
};

// Content (step 2): the German texts in the bundled JSON files and the German texts the app stores in the backend
// (trade names, construction types). The apps translate them when they show them, with fixtures/content-<lang>.json.
// These keys hold ids, routes, codes, names or notes for developers, never text for the user.
export const CONTENT_SKIPPED_KEYS = new Set([
  'id', 'route', 'fixtureRow', 'kind', 'screen', 'screenType', 'tradeId', 'tradeIds', 'awardedOfferIds', 'email',
  'firmId', 'measurementKey', 'scheduleState', 'documentId', 'progress', 'key', 'urgency', 'offerIds', 'fundingId',
  'path', 'from', 'to', 'note', 'decision', 'review', 'status', 'unit', 'firm', 'vendor', 'address', 'columns',
  'responsible', 'initial', 'initials',
]);

// ---------------------------------------------------------------------------------------------------------------
// Ordered JSON: String Catalogs have keys like "0" that a plain JS object would move to the front.

export function parseOrderedJson(text) {
  let i = 0;
  const ws = () => {
    while (i < text.length && ' \t\n\r'.includes(text[i])) i++;
  };
  const value = () => {
    ws();
    const c = text[i];
    if (c === '{') {
      i++;
      const map = new Map();
      ws();
      if (text[i] === '}') {
        i++;
        return map;
      }
      for (;;) {
        ws();
        const key = string();
        ws();
        if (text[i++] !== ':') throw new Error(`JSON: ':' expected at ${i}`);
        map.set(key, value());
        ws();
        if (text[i] === ',') {
          i++;
          continue;
        }
        if (text[i++] !== '}') throw new Error(`JSON: '}' expected at ${i}`);
        return map;
      }
    }
    if (c === '[') {
      i++;
      const list = [];
      ws();
      if (text[i] === ']') {
        i++;
        return list;
      }
      for (;;) {
        list.push(value());
        ws();
        if (text[i] === ',') {
          i++;
          continue;
        }
        if (text[i++] !== ']') throw new Error(`JSON: ']' expected at ${i}`);
        return list;
      }
    }
    if (c === '"') return string();
    const m = /^(?:true|false|null|-?\d+(?:\.\d+)?(?:[eE][-+]?\d+)?)/.exec(text.slice(i, i + 40));
    if (!m) throw new Error(`JSON: value expected at ${i}`);
    i += m[0].length;
    return JSON.parse(m[0]);
  };
  const string = () => {
    if (text[i] !== '"') throw new Error(`JSON: string expected at ${i}`);
    let j = i + 1;
    while (text[j] !== '"') j += text[j] === '\\' ? 2 : 1;
    const s = JSON.parse(text.slice(i, j + 1));
    i = j + 1;
    return s;
  };
  const v = value();
  ws();
  if (i !== text.length) throw new Error(`JSON: trailing content at ${i}`);
  return v;
}

export function stringifyOrderedJson(value, indent = '') {
  if (value instanceof Map) {
    if (value.size === 0) return '{}';
    const inner = indent + '  ';
    const parts = [...value].map(([k, v]) => `${inner}${JSON.stringify(k)}: ${stringifyOrderedJson(v, inner)}`);
    return `{\n${parts.join(',\n')}\n${indent}}`;
  }
  if (Array.isArray(value)) {
    if (value.length === 0) return '[]';
    const inner = indent + '  ';
    return `[\n${value.map((v) => inner + stringifyOrderedJson(v, inner)).join(',\n')}\n${indent}]`;
  }
  return JSON.stringify(value);
}

// ---------------------------------------------------------------------------------------------------------------
// Placeholders

// A C/Java format specifier. No space flag: "10 % der" is a percent sign followed by a word, not "% d".
const SPEC = /%(?:(\d+)\$)?([-+0#,']*\d*(?:\.\d+)?)(ll|l|hh|h|q|z|t|j)?([@dDiuUxXoOfFeEgGcCsSpb])/y;

/**
 * Splits a platform format string into literal text and placeholders.
 * Returns { canonical, specs } where canonical uses {n} and specs[n-1] is the original specifier without position
 * (e.g. "s", "02d", "@", "lld").
 */
export function canonicalize(text) {
  const specs = [];
  let out = '';
  let next = 1;
  let hasSpec = false;
  for (let i = 0; i < text.length; ) {
    if (text[i] === '%') {
      SPEC.lastIndex = i;
      const m = SPEC.exec(text);
      if (m) {
        const n = m[1] ? Number(m[1]) : next++;
        specs[n - 1] = `${m[2]}${m[3] ?? ''}${m[4]}`;
        out += `{${n}}`;
        i += m[0].length;
        hasSpec = true;
        continue;
      }
    }
    out += text[i++];
  }
  // In a format string "%%" is one percent sign; without placeholders the text is shown as it is.
  if (hasSpec) out = out.replaceAll('%%', '%');
  for (let n = 0; n < specs.length; n++) if (!specs[n]) throw new Error(`placeholder ${n + 1} missing in ${JSON.stringify(text)}`);
  return { canonical: out, specs };
}

export function placeholdersOf(canonical) {
  return [...canonical.matchAll(/\{(\d+)\}/g)].map((m) => Number(m[1])).sort((a, b) => a - b);
}

/** Writes a canonical text back as a platform format string, with the base text's specifiers. */
export function decanonicalize(canonical, specs, { positional }) {
  const escaped = specs.length > 0 ? canonical.replaceAll('%', '%%') : canonical;
  return escaped.replace(/\{(\d+)\}/g, (_, n) => {
    const spec = specs[Number(n) - 1];
    if (spec === undefined) throw new Error(`{${n}} has no placeholder in the German text`);
    return positional ? `%${n}$${spec}` : `%${spec}`;
  });
}

// ---------------------------------------------------------------------------------------------------------------
// Android strings.xml

const ENTITIES = { amp: '&', lt: '<', gt: '>', quot: '"', apos: "'" };

export function decodeAndroid(raw) {
  let s = raw.replace(/&(amp|lt|gt|quot|apos|#\d+|#x[0-9a-fA-F]+);/g, (_, e) =>
    e[0] === '#' ? String.fromCodePoint(e[1] === 'x' ? parseInt(e.slice(2), 16) : Number(e.slice(1))) : ENTITIES[e],
  );
  if (s.startsWith('"') && s.endsWith('"') && s.length >= 2) s = s.slice(1, -1);
  return s.replace(/\\(u[0-9a-fA-F]{4}|.)/g, (_, e) => {
    if (e[0] === 'u' && e.length === 5) return String.fromCharCode(parseInt(e.slice(1), 16));
    return { n: '\n', t: '\t' }[e] ?? e;
  });
}

export function encodeAndroid(text) {
  let s = text
    .replaceAll('\\', '\\\\')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll("'", "\\'")
    .replaceAll('"', '\\"')
    .replaceAll('\n', '\\n')
    .replaceAll('\t', '\\t');
  if (s.startsWith('@') || s.startsWith('?')) s = '\\' + s;
  s = s.replace(/^ +/, (m) => '\\u0020'.repeat(m.length)).replace(/ +$/, (m) => '\\u0020'.repeat(m.length));
  return s;
}

/** Reads the German strings.xml: [{ name, attrs, text }] in file order. */
export function readAndroidStrings(xml) {
  const out = [];
  for (const m of xml.matchAll(/<string\s+name="([^"]+)"([^>]*)>([\s\S]*?)<\/string>/g)) {
    out.push({ name: m[1], attrs: m[2].trim(), text: decodeAndroid(m[3]) });
  }
  if (/<(plurals|string-array)\b/.test(xml)) throw new Error('strings.xml: <plurals>/<string-array> are not supported by scripts/i18n');
  return out;
}

export function androidUnits(xml) {
  return readAndroidStrings(xml)
    .filter((s) => !/translatable="false"/.test(s.attrs))
    .map((s) => {
      const { canonical, specs } = canonicalize(s.text);
      return { platform: 'android', key: s.name, attrs: s.attrs, canonical, specs, text: s.text };
    });
}

export function renderAndroid(units, lang, translationFor) {
  const lines = [
    '<?xml version="1.0" encoding="utf-8"?>',
    `<!-- Generated by scripts/i18n from i18n/${lang}.json. Do not edit: change the translation there and run scripts/i18n. -->`,
    '<resources>',
  ];
  for (const u of units) {
    const t = translationFor(u);
    if (t === undefined) continue;
    const positional = u.specs.length > 1 || /%\d+\$/.test(u.text);
    const attrs = u.attrs ? ` ${u.attrs}` : '';
    lines.push(`    <string name="${u.key}"${attrs}>${encodeAndroid(decanonicalize(t, u.specs, { positional }))}</string>`);
  }
  lines.push('</resources>', '');
  return lines.join('\n');
}

export function renderLocalesConfig(config) {
  const langs = [config.base, ...config.languages];
  return [
    '<?xml version="1.0" encoding="utf-8"?>',
    '<!-- Generated by scripts/i18n from i18n/languages.json: the languages Android 13+ offers in the app\'s language setting. -->',
    '<locale-config xmlns:android="http://schemas.android.com/apk/res/android">',
    ...langs.map((l) => `    <locale android:name="${l}" />`),
    '</locale-config>',
    '',
  ].join('\n');
}

// ---------------------------------------------------------------------------------------------------------------
// iOS String Catalogs

export function iosUnits(catalog, file) {
  const out = [];
  for (const [key, entry] of catalog.get('strings')) {
    if (entry.get('shouldTranslate') === false) continue;
    const base = entry.get('localizations')?.get(catalog.get('sourceLanguage'))?.get('stringUnit')?.get('value');
    const source = file.endsWith('InfoPlist.xcstrings') ? base : key;
    if (source === undefined || source === '') continue;
    const { canonical, specs } = canonicalize(source);
    out.push({ platform: 'ios', file, key, canonical, specs, text: source });
  }
  return out;
}

export function applyIos(catalog, units, lang, translationFor) {
  const byKey = new Map(units.map((u) => [u.key, u]));
  for (const [key, entry] of catalog.get('strings')) {
    let locs = entry.get('localizations');
    const u = byKey.get(key);
    const t = u ? translationFor(u) : undefined;
    if (t === undefined) {
      locs?.delete(lang);
      continue;
    }
    if (!locs) entry.set('localizations', (locs = new Map()));
    const value = decanonicalize(t, u.specs, { positional: u.specs.length > 1 });
    locs.set(lang, new Map([['stringUnit', new Map([['state', 'translated'], ['value', value]])]]));
    // Xcode keeps the languages of an entry in alphabetical order.
    const sorted = [...locs].sort(([a], [b]) => (a < b ? -1 : a > b ? 1 : 0));
    entry.set('localizations', new Map(sorted));
  }
  return catalog;
}

// ---------------------------------------------------------------------------------------------------------------
// Content

const HAS_WORD = /[A-Za-zÄÖÜäöüß]{2}/;

export function contentUnits(json, file) {
  const out = [];
  const walk = (v, key, path) => {
    if (typeof v === 'string') {
      if (HAS_WORD.test(v)) out.push({ platform: 'content', file, key: path, canonical: v, specs: [], text: v });
    } else if (Array.isArray(v)) {
      v.forEach((x, i) => walk(x, key, `${path}[${i}]`));
    } else if (v && typeof v === 'object') {
      for (const [k, x] of Object.entries(v)) if (!CONTENT_SKIPPED_KEYS.has(k) && !(path === '' && k === 'meta')) walk(x, k, path ? `${path}.${k}` : k);
    }
  };
  walk(json, '', '');
  return out;
}

/**
 * fixtures/content-<lang>.json: what the apps translate when they show a text that is still German (docs/mehrsprachigkeit.md,
 * step 2). `exact` maps whole texts; `templates` are texts with {n} placeholders, most specific first, for texts the
 * app composes in code ("3 Tage überfällig"). Texts that are the same in both languages are left out.
 */
/** i18n/extra-texts.json: German texts outside the catalogs and JSON files, by group (e.g. stored names, code). */
export function extraTexts(json) {
  return Object.entries(json).filter(([k]) => k !== 'comment').flatMap(([, list]) => list);
}

export function renderContent(units, code, translationFor) {
  const exact = {};
  const templates = new Map();
  for (const u of units) {
    const t = translationFor(u);
    if (t === undefined || t === u.canonical) continue;
    if (/\{\d+\}/.test(u.canonical)) {
      // A template needs words of its own; "{1} · {2}" would match every text.
      if (/[A-Za-zÄÖÜäöüß]{2}/.test(u.canonical.replace(/\{\d+\}/g, ''))) templates.set(u.canonical, t);
    } else exact[u.canonical] = t;
  }
  const literal = (s) => s.replace(/\{\d+\}/g, '').length;
  const byKey = (a, b) => (a < b ? -1 : a > b ? 1 : 0);
  const sortedExact = Object.fromEntries(Object.entries(exact).sort(([a], [b]) => byKey(a, b)));
  const sortedTemplates = [...templates].sort(([a], [b]) => literal(b) - literal(a) || byKey(a, b));
  const numbered = numberedTexts(exact, templates);
  // Translations composed in the app's language around German data („Defect overdue: Riss …“): the app finds the
  // German parts in them. Only translations with words of their own.
  const english = [...new Set([...templates.values()])]
    .filter((t) => /[A-Za-z]{3}/.test(t.replace(/\{\d+\}/g, '')))
    .sort((a, b) => literal(b) - literal(a) || byKey(a, b));
  return JSON.stringify({
    language: code, generatedBy: `scripts/i18n from i18n/${code}.json`,
    exact: sortedExact, numbered, templates: sortedTemplates, composed: english,
  }, null, 2) + '\n';
}

/** Numbers in a text: „12“, „14.04.“, „250.000“, „10:00“. The app masks them the same way (ContentText). */
export const NUMBER = /\d+(?:[.,:]\d+)*\.?/g;

/**
 * Exact texts with their numbers as placeholders, so „8 Prüfschritte · abgenommen 27.11.“ finds the translation of
 * „9 Prüfschritte · abgenommen 14.04.“. A number of the translation must be one of the German text's (same digits).
 */
export function numberedTexts(exact, templates = new Map()) {
  const out = new Map();
  const conflicts = new Set();
  const digits = (s) => s.replace(/\D/g, '');
  for (const [de, en] of Object.entries(exact)) {
    const deNums = de.match(NUMBER);
    if (!deNums) continue;
    const enNums = en.match(NUMBER) ?? [];
    let i = 0;
    const maskedDe = de.replace(NUMBER, () => `{${++i}}`);
    if (!/[A-Za-zÄÖÜäöüß]{2}/.test(maskedDe.replace(/\{\d+\}/g, '')) || templates.has(maskedDe)) continue;
    const used = new Set();
    let ok = enNums.length === deNums.length;
    const maskedEn = ok ? en.replace(NUMBER, (n) => {
      const k = deNums.findIndex((d, j) => !used.has(j) && digits(d) === digits(n));
      if (k < 0) { ok = false; return n; }
      used.add(k);
      return `{${k + 1}}`;
    }) : '';
    if (!ok) continue;
    if (out.has(maskedDe) && out.get(maskedDe) !== maskedEn) conflicts.add(maskedDe);
    else out.set(maskedDe, maskedEn);
  }
  for (const c of conflicts) out.delete(c);
  return Object.fromEntries([...out].sort(([a], [b]) => (a < b ? -1 : a > b ? 1 : 0)));
}

// ---------------------------------------------------------------------------------------------------------------
// Translations

/** i18n/<lang>.json: { "texts": { German: translation }, "byKey": { "android:<name>" | "ios:<key>": translation } } */
export function readLanguage(text) {
  const json = JSON.parse(text);
  return { texts: json.texts ?? {}, byKey: json.byKey ?? {} };
}

export function renderLanguage(lang) {
  const sortObj = (o) => Object.fromEntries(Object.entries(o).sort(([a], [b]) => a.localeCompare(b, 'de')));
  return JSON.stringify({ texts: sortObj(lang.texts), byKey: sortObj(lang.byKey) }, null, 2) + '\n';
}

export function translator(lang) {
  return (u) => {
    const k = `${u.platform}:${u.key}`;
    const t = Object.hasOwn(lang.byKey, k) ? lang.byKey[k] : lang.texts[u.canonical];
    return t === undefined || t === '' ? undefined : t;
  };
}

/** Problems of one language against the German units. */
export function validate(units, lang) {
  const problems = [];
  const sources = new Map();
  for (const u of units) if (!sources.has(u.canonical)) sources.set(u.canonical, u);
  for (const [src, u] of sources) {
    const t = lang.texts[src];
    if (t === undefined || t === '') {
      const allOverridden = units.filter((x) => x.canonical === src).every((x) => lang.byKey[`${x.platform}:${x.key}`]);
      if (!allOverridden) problems.push({ kind: 'missing', source: src, where: `${u.platform}:${u.key}` });
    }
  }
  const check = (label, src, t) => {
    if (t === undefined || t === '') return;
    const a = placeholdersOf(src).join(',');
    const b = placeholdersOf(t).join(',');
    if (a !== b) problems.push({ kind: 'placeholders', source: label, detail: `German {${a}} vs translation {${b}}` });
  };
  for (const [src, t] of Object.entries(lang.texts)) {
    if (!sources.has(src)) problems.push({ kind: 'unused', source: src });
    else check(src, src, t);
  }
  const unitByKey = new Map(units.map((u) => [`${u.platform}:${u.key}`, u]));
  for (const [k, t] of Object.entries(lang.byKey)) {
    const u = unitByKey.get(k);
    if (!u) problems.push({ kind: 'unused', source: k });
    else check(k, u.canonical, t);
  }
  return problems;
}

// ---------------------------------------------------------------------------------------------------------------

export function run(argv = process.argv.slice(2), { root = DEFAULT_ROOT, log = console.log, error = console.error } = {}) {
  const { values } = parseArgs({ args: argv, options: { check: { type: 'boolean', default: false } } });
  const read = (p) => readFileSync(join(root, p), 'utf8');
  const config = JSON.parse(read(PATHS.config));
  const android = androidUnits(read(PATHS.androidBase));
  const catalogs = PATHS.iosCatalogs.filter((p) => existsSync(join(root, p))).map((p) => ({ path: p, catalog: parseOrderedJson(read(p)) }));
  const ios = catalogs.flatMap(({ path, catalog }) => iosUnits(catalog, path));
  const content = [
    ...PATHS.contentSources.flatMap((p) => contentUnits(JSON.parse(read(p)), p)),
    ...extraTexts(existsSync(join(root, PATHS.extraTexts)) ? JSON.parse(read(PATHS.extraTexts)) : {}).map((t) => ({
      platform: 'content', file: PATHS.extraTexts, key: t, canonical: t, specs: [], text: t,
    })),
  ];
  const units = [...android, ...ios, ...content];

  const outputs = new Map();
  const langFiles = new Map();
  let failed = false;
  for (const code of config.languages) {
    const langPath = PATHS.language(code);
    const lang = existsSync(join(root, langPath)) ? readLanguage(read(langPath)) : { texts: {}, byKey: {} };
    const problems = validate(units, lang);
    const missing = problems.filter((p) => p.kind === 'missing');
    const bad = problems.filter((p) => p.kind === 'placeholders');
    const unused = problems.filter((p) => p.kind === 'unused');
    for (const p of bad) error(`i18n ${code}: placeholders differ in ${JSON.stringify(p.source)}: ${p.detail}`);
    for (const p of unused) log(`i18n ${code}: not used any more (German text changed or removed): ${JSON.stringify(p.source)}`);
    if (bad.length) failed = true;
    if (values.check && missing.length) {
      failed = true;
      for (const p of missing.slice(0, 20)) error(`i18n ${code}: no translation for ${JSON.stringify(p.source)} (${p.where})`);
      if (missing.length > 20) error(`i18n ${code}: … and ${missing.length - 20} more`);
    }
    const t = translator(lang);
    outputs.set(PATHS.androidLang(code), renderAndroid(android, code, t));
    outputs.set(PATHS.content(code), renderContent(units, code, t));
    for (const { path, catalog } of catalogs) applyIos(catalog, ios.filter((u) => u.file === path), code, t);
    // New German texts are added empty, so a translator sees exactly what is left to do.
    const filled = { texts: { ...lang.texts }, byKey: lang.byKey };
    for (const p of missing) if (!(p.source in filled.texts)) filled.texts[p.source] = '';
    langFiles.set(langPath, renderLanguage(filled));
    log(`i18n ${code}: ${new Set(units.map((u) => u.canonical)).size - missing.length} of ${new Set(units.map((u) => u.canonical)).size} texts translated`);
  }
  outputs.set(PATHS.androidLocales, renderLocalesConfig(config));
  for (const { path, catalog } of catalogs) outputs.set(path, stringifyOrderedJson(catalog));

  if (values.check) {
    for (const [p, content] of outputs) {
      const current = existsSync(join(root, p)) ? read(p) : null;
      const same = p.endsWith('.xcstrings') && current !== null ? sameCatalog(current, content) : current === content;
      if (!same) {
        failed = true;
        error(`i18n: ${p} is out of date. Run scripts/i18n.`);
      }
    }
    return failed ? 1 : 0;
  }
  for (const [p, content] of [...outputs, ...langFiles]) {
    mkdirSync(dirname(join(root, p)), { recursive: true });
    writeFileSync(join(root, p), content);
  }
  return failed ? 1 : 0;
}

/** Xcode rewrites catalogs in its own layout; compare content, not bytes. */
function sameCatalog(a, b) {
  const norm = (t) => JSON.stringify(toPlain(parseOrderedJson(t)));
  return norm(a) === norm(b);
}

function toPlain(v) {
  if (v instanceof Map) return [...v].sort(([a], [b]) => (a < b ? -1 : 1)).map(([k, x]) => [k, toPlain(x)]);
  if (Array.isArray(v)) return v.map(toPlain);
  return v;
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  process.exitCode = run();
}
