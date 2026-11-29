import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { decodePng } from '../lib/png.mjs';

// Measures what M1 §4 only reasoned: that Modifier.cssShadow (Paint.setShadowLayer, blur → radius
// (σ − 0.5) / 0.57735) draws the same shadow as the Chrome references. The Paparazzi goldens of the gallery are
// compared with the prototype references of the screens that show the same component. No coordinates are
// hard-coded: every fill is found by its exact token colour.

const REPO = join(dirname(fileURLToPath(import.meta.url)), '..', '..');
const read = (rel) => decodePng(readFileSync(join(REPO, rel)));
const TOKENS = readFileSync(join(REPO, 'android/app/src/main/java/de/baupilot/designsystem/Tokens.kt'), 'utf8');

// Light and dark RGB of a ColorToken, parsed from the generated Tokens.kt.
function tokenRgb(name) {
  const m = TOKENS.match(new RegExp(`val ${name} = ColorToken\\(Color\\(0x([0-9A-Fa-f]{8})\\), Color\\(0x([0-9A-Fa-f]{8})\\)\\)`));
  assert.ok(m, `Tokens.kt has no ColorToken ${name}`);
  const rgb = (hex) => [0, 2, 4].map((i) => parseInt(hex.slice(2 + i, 4 + i), 16));
  return { light: rgb(m[1]), dark: rgb(m[2]) };
}

const pixel = (img, x, y) => {
  const i = (y * img.width + x) * 4;
  return [img.data[i], img.data[i + 1], img.data[i + 2]];
};
const same = (a, b) => a[0] === b[0] && a[1] === b[1] && a[2] === b[2];

// Bounding boxes of the 4-connected regions of one exact colour that have at least `minPixels` pixels.
function regions(img, rgb, minPixels) {
  const { width: W, height: H } = img;
  const seen = new Uint8Array(W * H);
  const out = [];
  for (let start = 0; start < W * H; start += 1) {
    if (seen[start] || !same(pixel(img, start % W, (start / W) | 0), rgb)) continue;
    const stack = [start];
    seen[start] = 1;
    let x0 = W, y0 = H, x1 = -1, y1 = -1, n = 0;
    while (stack.length) {
      const p = stack.pop();
      const x = p % W, y = (p / W) | 0;
      n += 1;
      x0 = Math.min(x0, x); x1 = Math.max(x1, x); y0 = Math.min(y0, y); y1 = Math.max(y1, y);
      for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
        const nx = x + dx, ny = y + dy;
        if (nx < 0 || ny < 0 || nx >= W || ny >= H) continue;
        const q = ny * W + nx;
        if (!seen[q] && same(pixel(img, nx, ny), rgb)) { seen[q] = 1; stack.push(q); }
      }
    }
    if (n >= minPixels) out.push({ x: x0, y: y0, w: x1 - x0 + 1, h: y1 - y0 + 1 });
  }
  return out;
}

// FAB: Home and the gallery both show the extended FAB as a 411 × 168 px fill (radius 16 dp @3x). The fill is
// the one region of the token colour whose box has these sizes.
const FAB_W = 411, FAB_H = 168, RING = 24;

for (const mode of ['light', 'dark']) {
  test(`FAB halo in the GalleryButtons golden equals the Home reference (${mode})`, () => {
    const fill = tokenRgb('primaryContainer')[mode];
    const ref = read(`design/reference/android/Home_${mode}.png`);
    const gal = read(`android/app/src/test/goldens/GalleryButtons_${mode}.png`);
    const find = (img, what) => {
      const found = regions(img, fill, 5000).filter((r) => r.w === FAB_W && r.h === FAB_H);
      assert.equal(found.length, 1, `${what}: expected one ${FAB_W}x${FAB_H} FAB fill, found ${found.length}`);
      return found[0];
    };
    const a = find(ref, 'Home reference');
    const b = find(gal, 'GalleryButtons golden');
    // The ring: 24 px left, above and below the fill (the right side is the screen edge in Home).
    let compared = 0, differing = 0;
    for (let dy = -RING; dy < FAB_H + RING; dy += 1) {
      for (let dx = -RING; dx < FAB_W; dx += 1) {
        if (dx >= 0 && dy >= 0 && dy < FAB_H) continue;
        const p = pixel(ref, a.x + dx, a.y + dy);
        const q = pixel(gal, b.x + dx, b.y + dy);
        compared += 1;
        if (!same(p, q)) differing += 1;
      }
    }
    console.log(`FAB halo ${mode}: ${differing} of ${compared} ring pixels differ`);
    assert.equal(differing, 0, `${differing} of ${compared} ring pixels differ`);
  });
}

test('DocumentPreview alpha profile matches the DokViewer reference', () => {
  const paper = tokenRgb('docPaper').light;
  const ref = read('design/reference/android/DokViewer_light.png');
  const gal = read('android/app/src/test/goldens/GalleryDocuments_light.png');
  const page = (img, what) => {
    const found = regions(img, paper, 20000);
    assert.equal(found.length, 1, `${what}: expected one paper region, found ${found.length}`);
    return found[0];
  };
  const a = page(ref, 'DokViewer reference');
  const b = page(gal, 'GalleryDocuments golden');
  assert.deepEqual([a.w, a.h], [b.w, b.h], 'page sizes differ');
  // The two screens have different backgrounds, so the shadow is compared as alpha = 1 − colour / background,
  // with the background taken 80 px left of the page at mid-height (outside the shadow).
  const bg = (img, p) => pixel(img, p.x - 80, p.y + (p.h >> 1))[0];
  const bgA = bg(ref, a), bgB = bg(gal, b);
  const x = (p) => p.x + (p.w >> 1);
  let rows = 0, worst = 0;
  for (let k = 1; k < 80; k += 1) {
    const ca = pixel(ref, x(a), a.y + a.h - 1 + k)[0];
    // The reference column ends at the next screen element (a lighter band): stop there.
    if (ca > bgA) break;
    const cb = pixel(gal, x(b), b.y + b.h - 1 + k)[0];
    worst = Math.max(worst, Math.abs((1 - ca / bgA) - (1 - cb / bgB)));
    rows += 1;
  }
  console.log(`DocumentPreview alpha: ${rows} rows below the page, max |Δα| = ${worst.toFixed(4)}`);
  assert.ok(rows >= 40, `only ${rows} comparable rows`);
  assert.ok(worst <= 0.005, `max |Δα| = ${worst.toFixed(4)}`);
});
