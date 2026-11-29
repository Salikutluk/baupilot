import { test } from 'node:test';
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..', '..');
const tracked = () =>
  execFileSync('git', ['-C', ROOT, 'ls-files'], { encoding: 'utf8' }).split('\n').filter(Boolean);

test('no archive is tracked', () => {
  const zips = tracked().filter((f) => /\.zip$/i.test(f));
  assert.deepEqual(zips, [], `tracked archives: ${zips.join(', ')}`);
});

test('.gitignore ignores archives', () => {
  const lines = readFileSync(join(ROOT, '.gitignore'), 'utf8').split('\n');
  assert.ok(lines.includes('*.zip'), '.gitignore lacks "*.zip"');
});

test('no .DS_Store is tracked', () => {
  const files = tracked().filter((f) => f.split('/').pop() === '.DS_Store');
  assert.deepEqual(files, [], `tracked .DS_Store: ${files.join(', ')}`);
});
