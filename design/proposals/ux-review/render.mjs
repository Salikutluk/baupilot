// Design proposals only (not part of the frozen design): renders a proposal prototype with the repo's own
// template engine (scripts/render-prototype.mjs `expand`, scripts/lib/prototype.mjs) and the app fonts.
// <dc-import name="X"> resolves here first, then in design/prototype.
//
//   node design/proposals/ux-review/render.mjs <file.dc.html> <ios|android> <light|dark> <out.png>
//     <file> is a path, or a bare name looked up here, then in design/prototype.
//   node design/proposals/ux-review/render.mjs --compose <out.png> <title> <label=png> [<label=png> …]
//     side by side at 390 pt per screen, @3x.
import { execFileSync } from 'node:child_process';
import { existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { expand } from '../../../scripts/render-prototype.mjs';
import { evalRenderVals, readPrototype } from '../../../scripts/lib/prototype.mjs';

const HERE = dirname(fileURLToPath(import.meta.url));
const ROOT = resolve(HERE, '../../..');
const PROTO = join(ROOT, 'design', 'prototype');
const FONTS = {
  ios: ['Inter', [400, 500, 600, 700].map((w) => [w, join(ROOT, 'ios/Baupilot/Resources/Fonts', `Inter-${{ 400: 'Regular', 500: 'Medium', 600: 'SemiBold', 700: 'Bold' }[w]}.ttf`)])],
  android: ['Roboto', [[400, 'roboto_regular'], [500, 'roboto_medium'], [700, 'roboto_bold']].map(([w, f]) => [w, join(ROOT, 'android/app/src/main/res/font', `${f}.ttf`)])],
};

const find = (f) => [resolve(f), join(HERE, f), join(PROTO, f)].find(existsSync) ?? (() => { throw new Error(`no ${f}`); })();

function body(path, dark) {
  const { template } = readPrototype(path);
  return expand(template, evalRenderVals(path, { dark }), (name, d) => body(find(`${name}.dc.html`), d));
}

function chrome() {
  const cache = join(process.env.HOME ?? '', 'Library/Caches/ms-playwright');
  for (const dir of readdirSync(cache).filter((d) => d.startsWith('chromium_headless_shell-')).sort().reverse()) {
    for (const sub of readdirSync(join(cache, dir))) {
      const bin = join(cache, dir, sub, 'chrome-headless-shell');
      if (existsSync(bin)) return bin;
    }
  }
  throw new Error('no chrome-headless-shell');
}

function shoot(html, out, w, h) {
  const tmp = mkdtempSync(join(tmpdir(), 'proposal-'));
  try {
    writeFileSync(join(tmp, 'p.html'), html);
    mkdirSync(dirname(resolve(out)), { recursive: true });
    execFileSync(chrome(), ['--headless', '--hide-scrollbars', '--force-device-scale-factor=3', `--window-size=${w},${h}`,
      '--allow-file-access-from-files', '--default-background-color=00000000', '--virtual-time-budget=10000',
      `--screenshot=${resolve(out)}`, `file://${join(tmp, 'p.html')}`], { stdio: 'ignore' });
  } finally { rmSync(tmp, { recursive: true, force: true }); }
}

const [, , a, ...rest] = process.argv;
if (a === '--compose') {
  const [out, title, ...items] = rest;
  const cols = items.map((s) => { const i = s.indexOf('='); return [s.slice(0, i), resolve(s.slice(i + 1))]; });
  const w = cols.length * 390 + (cols.length + 1) * 24;
  const html = `<!doctype html><meta charset="utf-8"><style>@font-face{font-family:Inter;font-weight:600;src:url("file://${FONTS.ios[1][2][1]}")}
body{margin:0;background:#E7E5E0;font-family:Inter;color:#17191C}h1{font-size:20px;margin:0;padding:20px 24px 0}
.r{display:flex;gap:24px;padding:16px 24px 24px}.c{display:flex;flex-direction:column;gap:10px;font-size:15px}
img{width:390px;height:844px;border-radius:18px;box-shadow:0 0 0 1px #0002}</style>
<h1>${title}</h1><div class="r">${cols.map(([l, p]) => `<div class="c"><span>${l}</span><img src="file://${p}"></div>`).join('')}</div>`;
  shoot(html, out, w, 844 + 110);
} else {
  const [platform, mode, out] = rest;
  const path = find(a);
  const src = readFileSync(path, 'utf8');
  const style = /<helmet>[\s\S]*?<style>([\s\S]*?)<\/style>/.exec(src)?.[1] ?? '';
  const [family, files] = FONTS[platform];
  const faces = files.map(([w, f]) => `@font-face{font-family:${family};font-weight:${w};src:url("file://${f}")}`).join('');
  shoot(`<!doctype html><html lang="de"><head><meta charset="utf-8"><style>${faces}${style}</style></head><body>${body(path, mode === 'dark')}</body></html>`, out, 390, 844);
}
process.stdout.write(`${resolve(rest[a === '--compose' ? 0 : 2])}\n`);
