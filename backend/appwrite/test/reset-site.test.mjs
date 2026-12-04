import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { ENDPOINT, PROJECT_ID, parseRecovery, submitRecovery, validate } from '../sites/reset/reset.js';

const config = JSON.parse(readFileSync(new URL('../appwrite.config.json', import.meta.url), 'utf8'));

test('the page talks to the configured Frankfurt project', () => {
  assert.equal(ENDPOINT, config.endpoint);
  assert.equal(PROJECT_ID, config.projectId);
});

test('parseRecovery needs userId and secret', () => {
  assert.deepEqual(parseRecovery('?userId=u1&secret=s3&expire=x'), { userId: 'u1', secret: 's3' });
  assert.equal(parseRecovery('?userId=u1'), null);
  assert.equal(parseRecovery(''), null);
});

test('validate: length and repetition', () => {
  assert.match(validate('kurz', 'kurz'), /mindestens 8/);
  assert.match(validate('langes-pw-1', 'langes-pw-2'), /stimmen nicht/);
  assert.equal(validate('langes-pw-1', 'langes-pw-1'), null);
});

test('submitRecovery sends updateRecovery and maps the answers', async () => {
  const calls = [];
  const fetchOk = async (url, init) => { calls.push({ url, init }); return { ok: true, status: 200 }; };
  const ok = await submitRecovery(fetchOk, { userId: 'u1', secret: 's3' }, 'langes-pw-1');
  assert.equal(ok.ok, true);
  assert.equal(calls[0].url, 'https://fra.cloud.appwrite.io/v1/account/recovery');
  assert.equal(calls[0].init.method, 'PUT');
  assert.equal(calls[0].init.headers['X-Appwrite-Project'], 'baupilot');
  assert.deepEqual(JSON.parse(calls[0].init.body), { userId: 'u1', secret: 's3', password: 'langes-pw-1' });
  assert.match((await submitRecovery(async () => ({ ok: false, status: 401 }), { userId: 'u', secret: 's' }, 'x')).text, /abgelaufen/);
  assert.match((await submitRecovery(async () => ({ ok: false, status: 500 }), { userId: 'u', secret: 's' }, 'x')).text, /nicht geändert/);
  assert.match((await submitRecovery(async () => { throw new Error('offline'); }, { userId: 'u', secret: 's' }, 'x')).text, /Keine Verbindung/);
});
