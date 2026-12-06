import { test } from 'node:test';
import assert from 'node:assert/strict';
import { expand, renderBody } from '../render-prototype.mjs';

test('expand interpolates, repeats and branches like the design canvas', () => {
  const html = '<p>{{t.a}}</p><sc-for list="{{rows}}" as="r"><i>{{r.n}}</i><sc-if value="{{r.on}}">!</sc-if></sc-for>';
  assert.equal(expand(html, { t: { a: 'A' }, rows: [{ n: 1, on: true }, { n: 2, on: false }] }, () => ''), '<p>A</p><i>1</i>!<i>2</i>');
});

test('nested sc-for of the same tag closes at its own end', () => {
  const html = '<sc-for list="{{g}}" as="x"><sc-for list="{{x}}" as="y">{{y}}</sc-for>|</sc-for>';
  assert.equal(expand(html, { g: [[1, 2], [3]] }, () => ''), '12|3|');
});

test('a dark wrapper renders the screen with dark = true', () => {
  const light = renderBody('IosProfil.dc.html');
  const dark = renderBody('IosProfilDark.dc.html');
  assert.match(light, /#F5F4F1/);
  assert.match(dark, /#121417/);
  assert.match(dark, /Max Mustermann/);
});
