import { test } from 'node:test';
import assert from 'node:assert/strict';
import { cpSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import {
  canonicalize,
  decanonicalize,
  decodeAndroid,
  encodeAndroid,
  parseOrderedJson,
  run,
  stringifyOrderedJson,
  validate,
} from '../i18n.mjs';

const REPO = join(dirname(fileURLToPath(import.meta.url)), '..', '..');
const quiet = { log: () => {}, error: () => {} };

test('placeholders become {n} and come back with the German specifier', () => {
  assert.deepEqual(canonicalize('%1$d von %2$s erledigt'), { canonical: '{1} von {2} erledigt', specs: ['d', 's'] });
  assert.deepEqual(canonicalize('%@ am %02d.%02d.'), { canonical: '{1} am {2}.{3}.', specs: ['@', '02d', '02d'] });
  assert.deepEqual(canonicalize('%1$d %% von %2$s'), { canonical: '{1} % von {2}', specs: ['d', 's'] });
  // Without a placeholder a percent sign is just text, also before a word ("% vom", "10 % der").
  assert.deepEqual(canonicalize('% vom Auftrag'), { canonical: '% vom Auftrag', specs: [] });
  assert.deepEqual(canonicalize('unter 10 % der Prognose'), { canonical: 'unter 10 % der Prognose', specs: [] });
  assert.equal(decanonicalize('{2} of {1} done, 5 %', ['d', 's'], { positional: true }), '%2$s of %1$d done, 5 %%');
  assert.equal(decanonicalize('Decrease {1}', ['s'], { positional: false }), 'Decrease %s');
  assert.throws(() => decanonicalize('{3}', ['s'], { positional: true }));
});

test('Android values survive decode and encode', () => {
  for (const raw of ['Ich habe die\\u0020', 'Fenster &amp; Türen', "I don\\'t", '\\"Zitat\\"', 'a\\nb', '\\@home']) {
    assert.equal(encodeAndroid(decodeAndroid(raw)), raw);
  }
});

test('String Catalogs are written back byte for byte', () => {
  const path = join(REPO, 'ios/Baupilot/Resources/Localizable.xcstrings');
  const text = readFileSync(path, 'utf8');
  assert.equal(stringifyOrderedJson(parseOrderedJson(text)), text);
});

test('validate reports missing texts and placeholder mismatches', () => {
  const units = [
    { platform: 'android', key: 'a', canonical: 'Tag {1}' },
    { platform: 'ios', key: 'Hallo', canonical: 'Hallo' },
  ];
  const problems = validate(units, { texts: { 'Tag {1}': 'Day', Alt: 'Old' }, byKey: {} });
  assert.deepEqual(problems.map((p) => p.kind).sort(), ['missing', 'placeholders', 'unused']);
  assert.deepEqual(validate(units, { texts: { 'Tag {1}': 'Day {1}' }, byKey: { 'ios:Hallo': 'Hello' } }), []);
});

test('the repository is in sync: every language complete, platform files generated', () => {
  assert.equal(run(['--check'], { root: REPO, ...quiet }), 0);
});

test('a new German text is added empty to the language file and fails the check', () => {
  const root = mkdtempSync(join(tmpdir(), 'i18n-'));
  try {
    for (const p of ['i18n', 'fixtures', 'android/app/src/main/res', 'ios/Baupilot/Resources']) cpSync(join(REPO, p), join(root, p), { recursive: true });
    const base = join(root, 'android/app/src/main/res/values/strings.xml');
    writeFileSync(base, readFileSync(base, 'utf8').replace('</resources>', '    <string name="probe_new">Ganz neu</string>\n</resources>'));
    assert.equal(run(['--check'], { root, ...quiet }), 1);
    assert.equal(run([], { root, ...quiet }), 0);
    const en = JSON.parse(readFileSync(join(root, 'i18n/en.json'), 'utf8'));
    assert.equal(en.texts['Ganz neu'], '');
    en.texts['Ganz neu'] = 'Brand new';
    writeFileSync(join(root, 'i18n/en.json'), JSON.stringify(en));
    assert.equal(run([], { root, ...quiet }), 0);
    assert.match(readFileSync(join(root, 'android/app/src/main/res/values-en/strings.xml'), 'utf8'), /name="probe_new">Brand new</);
    assert.equal(run(['--check'], { root, ...quiet }), 0);
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
});

test('numbered texts: numbers become placeholders when the translation keeps them', async () => {
  const { numberedTexts } = await import('../i18n.mjs');
  const out = numberedTexts({
    '9 Prüfschritte · abgenommen 14.04.': '9 check steps · accepted 14.04.',
    'Eigenkapital 7.360 €': 'Equity 7,360 €',
    '3 von 4': 'three of four',
    '12 €': '12 €',
  });
  assert.deepEqual(out, {
    '{1} Prüfschritte · abgenommen {2}': '{1} check steps · accepted {2}',
    'Eigenkapital {1} €': 'Equity {1} €',
  });
});
