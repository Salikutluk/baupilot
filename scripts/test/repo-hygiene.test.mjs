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

test('node --test gets no directory argument', () => {
  // Node 24 on the CI runner treats `node --test test/` as a module path and fails with
  // "Cannot find module '…/scripts/test'"; Node 26 accepts a directory. Without an argument
  // both discover scripts/test/*.test.mjs.
  const files = ['.github/workflows/ci.yml', 'scripts/package.json', 'README.md'];
  const offenders = [];
  for (const file of files) {
    readFileSync(join(ROOT, file), 'utf8')
      .split('\n')
      .forEach((line, i) => {
        if (/node --test\s+(\.\/)?test\/?(?![\w-])/.test(line)) offenders.push(`${file}:${i + 1}: ${line.trim()}`);
      });
  }
  assert.deepEqual(
    offenders,
    [],
    `"node --test" must have no path argument (Node 24 on the CI runner rejects a directory):\n${offenders.join('\n')}`,
  );
});
