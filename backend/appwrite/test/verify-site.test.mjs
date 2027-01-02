import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { ENDPOINT, PROJECT_ID, mount, parseVerification, submitVerification } from '../sites/verify/verify.js';

const config = JSON.parse(readFileSync(new URL('../appwrite.config.json', import.meta.url), 'utf8'));

test('the page talks to the configured self-hosted project', () => {
  assert.equal(ENDPOINT, config.endpoint);
  assert.equal(PROJECT_ID, config.projectId);
});

test('parseVerification needs userId and secret', () => {
  assert.deepEqual(parseVerification('?userId=u1&secret=s3&expire=x'), { userId: 'u1', secret: 's3' });
  assert.equal(parseVerification('?secret=s3'), null);
  assert.equal(parseVerification(''), null);
});

test('submitVerification sends updateVerification and maps the answers', async () => {
  const calls = [];
  const ok = await submitVerification(async (url, init) => { calls.push({ url, init }); return { ok: true, status: 200 }; }, { userId: 'u1', secret: 's3' });
  assert.equal(ok.ok, true);
  assert.match(ok.text, /bestätigt/);
  assert.equal(calls[0].url, 'https://api.mybaupilot.app/v1/account/verification');
  assert.equal(calls[0].init.method, 'PUT');
  assert.equal(calls[0].init.headers['X-Appwrite-Project'], 'baupilot');
  assert.deepEqual(JSON.parse(calls[0].init.body), { userId: 'u1', secret: 's3' });
  const expired = await submitVerification(async () => ({ ok: false, status: 401 }), { userId: 'u1', secret: 's3' });
  assert.match(expired.text, /abgelaufen/);
  const limited = await submitVerification(async () => ({ ok: false, status: 429 }), { userId: 'u1', secret: 's3' });
  assert.match(limited.text, /Zu viele/);
  const offline = await submitVerification(async () => { throw new TypeError('fetch failed'); }, { userId: 'u1', secret: 's3' });
  assert.match(offline.text, /Keine Verbindung/);
});

test('mount confirms at once and says when the link is incomplete', async () => {
  const message = { textContent: '' };
  const doc = { getElementById: () => message };
  await mount(doc, { search: '' }, async () => assert.fail('no call without parameters'));
  assert.match(message.textContent, /unvollständig/);
  await mount(doc, { search: '?userId=u1&secret=s3' }, async () => ({ ok: true, status: 200 }));
  assert.match(message.textContent, /ist bestätigt/);
});

test('the page has the status region the script writes to', () => {
  const html = readFileSync(new URL('../sites/verify/index.html', import.meta.url), 'utf8');
  assert.match(html, /id="message"/);
  assert.match(html, /src="verify.js"/);
});
