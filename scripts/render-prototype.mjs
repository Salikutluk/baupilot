// Renders design prototypes (design/prototype/*.dc.html) to reference PNGs (1170 × 2532, 390 × 844 @3x) with a
// headless Chromium: the template is expanded here ({{…}}, <sc-for>, <sc-if>, <dc-import>), the fonts come from the
// app projects (Inter for iOS, Roboto for Android), nothing is loaded from the network.
//
//   scripts/render-prototype IosProjektAnlegen.dc.html [more …] [--out design/reference] [--chrome <path>]
//     [--web-fonts] [--flag=<chrome flag> …]
//
// The output name follows design/screens.md: <Name>_<light|dark>.png under <out>/<ios|android>/.
import { execFileSync } from 'node:child_process';
import { existsSync, mkdirSync, mkdtempSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { basename, dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { parseArgs } from 'node:util';
import { readFileSync } from 'node:fs';
import { evalRenderVals, readPrototype } from './lib/prototype.mjs';
import { parseScreens } from './lib/screens.mjs';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const PROTO = join(ROOT, 'design', 'prototype');
const FONTS = {
  Inter: [400, 500, 600, 700].map((w) => [w, join(ROOT, 'ios/Baupilot/Resources/Fonts', `Inter-${{ 400: 'Regular', 500: 'Medium', 600: 'SemiBold', 700: 'Bold' }[w]}.ttf`)]),
  Roboto: [[400, 'roboto_regular'], [500, 'roboto_medium'], [700, 'roboto_bold']].map(([w, f]) => [w, join(ROOT, 'android/app/src/main/res/font', `${f}.ttf`)]),
};

/** Evaluates `expr` against `scope` (repo-owned design files, not a sandbox). */
function evaluate(expr, scope) {
  // eslint-disable-next-line no-new-func
  return new Function('scope', `with (scope) { return (${expr}); }`)(scope);
}

const interpolate = (text, scope) => text.replace(/\{\{([\s\S]*?)\}\}/g, (_, e) => {
  const v = evaluate(e, scope);
  return v === undefined || v === null || v === false ? '' : String(v);
});

const attr = (attrs, name) => new RegExp(`${name}="([^"]*)"`).exec(attrs)?.[1];
const OPEN = /<(sc-for|sc-if|dc-import)\b([^>]*)>/;

/** The end of the element opened at `from` (index after its open tag), nesting of the same tag counted. */
function closing(html, tag, from) {
  const re = new RegExp(`<(/?)${tag}\\b[^>]*>`, 'g');
  re.lastIndex = from;
  let depth = 1;
  for (let m; (m = re.exec(html));) {
    depth += m[1] ? -1 : 1;
    if (depth === 0) return { start: m.index, end: re.lastIndex };
  }
  throw new Error(`render: <${tag}> is not closed`);
}

export function expand(html, scope, importer) {
  let out = '';
  let rest = html;
  for (let m; (m = OPEN.exec(rest));) {
    out += interpolate(rest.slice(0, m.index), scope);
    const [open, tag, attrs] = m;
    const after = m.index + open.length;
    const end = closing(rest, tag, after);
    const inner = rest.slice(after, end.start);
    if (tag === 'sc-for') {
      const list = evaluate(/^\{\{([\s\S]*)\}\}$/.exec(attr(attrs, 'list'))[1], scope) ?? [];
      const as = attr(attrs, 'as');
      for (const item of list) out += expand(inner, { ...scope, [as]: item }, importer);
    } else if (tag === 'sc-if') {
      if (evaluate(/^\{\{([\s\S]*)\}\}$/.exec(attr(attrs, 'value'))[1], scope)) out += expand(inner, scope, importer);
    } else {
      const dark = attr(attrs, 'dark');
      out += importer(attr(attrs, 'name'), dark ? Boolean(evaluate(/^\{\{([\s\S]*)\}\}$/.exec(dark)[1], scope)) : false);
    }
    rest = rest.slice(end.end);
  }
  return out + interpolate(rest, scope);
}

/** The body HTML of `file` (a .dc.html under design/prototype) with `dark`. */
export function renderBody(file, dark = false) {
  const path = join(PROTO, file);
  const { template } = readPrototype(path);
  const vals = evalRenderVals(path, { dark });
  return expand(template, vals, (name, d) => renderBody(`${name}.dc.html`, d));
}

export function page(file, family, webFonts) {
  const html = readFileSync(join(PROTO, file), 'utf8');
  const style = /<helmet>[\s\S]*?<style>([\s\S]*?)<\/style>/.exec(html)?.[1] ?? '';
  // The app's TTFs by default (offline, reproducible); `--web-fonts` loads the helmet's Google Fonts <link> instead.
  const link = webFonts ? (/<helmet>[\s\S]*?(<link\b[^>]*>)/.exec(html)?.[1] ?? '') : '';
  const faces = webFonts ? '' : FONTS[family].map(([w, f]) => `@font-face{font-family:${family};font-weight:${w};src:url("file://${f}")}`).join('');
  return `<!doctype html><html lang="de"><head><meta charset="utf-8">${link}<style>${faces}${style}</style></head>`
    + `<body>${renderBody(file)}</body></html>`;
}

function chromePath(given) {
  if (given) return given;
  const cache = join(process.env.HOME ?? '', 'Library/Caches/ms-playwright');
  const shells = existsSync(cache) ? readdirSync(cache).filter((d) => d.startsWith('chromium_headless_shell-')).sort() : [];
  for (const dir of shells.reverse()) {
    for (const sub of readdirSync(join(cache, dir))) {
      const bin = join(cache, dir, sub, 'chrome-headless-shell');
      if (existsSync(bin)) return bin;
    }
  }
  throw new Error('render: no chrome-headless-shell found; pass --chrome <path>');
}

function main() {
  const { values, positionals } = parseArgs({
    allowPositionals: true, options: { out: { type: 'string' }, chrome: { type: 'string' }, 'web-fonts': { type: 'boolean' }, flag: { type: 'string', multiple: true } },
  });
  const out = resolve(values.out ?? join(ROOT, 'design', 'reference'));
  const chrome = chromePath(values.chrome);
  const screens = parseScreens(readFileSync(join(ROOT, 'design', 'screens.md'), 'utf8'), { includeNew: true });
  const tmp = mkdtempSync(join(tmpdir(), 'render-'));
  try {
    for (const file of positionals) {
      const lightFile = file.replace(/Dark\.dc\.html$/, '.dc.html');
      const screen = screens.find((s) => s.iosFile === lightFile || s.androidFile === lightFile);
      if (!screen) throw new Error(`render: ${file} is not listed in design/screens.md`);
      const platform = screen.iosFile === lightFile ? 'ios' : 'android';
      const mode = file.endsWith('Dark.dc.html') ? 'dark' : 'light';
      const html = join(tmp, `${basename(file, '.dc.html')}.html`);
      writeFileSync(html, page(file, platform === 'ios' ? 'Inter' : 'Roboto', Boolean(values['web-fonts'])));
      mkdirSync(join(out, platform), { recursive: true });
      const png = join(out, platform, `${screen.name}_${mode}.png`);
      execFileSync(chrome, [
        '--headless', '--hide-scrollbars', '--force-device-scale-factor=3', '--window-size=390,844',
        '--allow-file-access-from-files', '--default-background-color=00000000', '--virtual-time-budget=10000', ...(values.flag ?? []), `--screenshot=${png}`, `file://${html}`,
      ], { stdio: 'ignore' });
      process.stdout.write(`${png}\n`);
    }
  } finally {
    rmSync(tmp, { recursive: true, force: true });
  }
}

if (process.argv[1] === fileURLToPath(import.meta.url)) main();
