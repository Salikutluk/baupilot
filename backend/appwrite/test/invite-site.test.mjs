import { test } from 'node:test';
import assert from 'node:assert/strict';
import { APP_LINK, appLink, mount } from '../sites/invite/invite.js';

const search = '?membershipId=m1&userId=u1&secret=s%2B3&teamId=p-musterweg-12&extra=x';

test('appLink forwards exactly the four invitation parameters to the app', () => {
  const link = appLink(search);
  assert.ok(link.startsWith(`${APP_LINK}?`));
  const params = new URLSearchParams(link.slice(APP_LINK.length + 1));
  assert.deepEqual(Object.fromEntries(params), { teamId: 'p-musterweg-12', membershipId: 'm1', userId: 'u1', secret: 's+3' });
});

test('appLink refuses incomplete links and teams that are no project team', () => {
  assert.equal(appLink('?teamId=p-x&membershipId=m1&userId=u1'), null);
  assert.equal(appLink('?teamId=bauherr&membershipId=m1&userId=u1&secret=s'), null);
  assert.equal(appLink(''), null);
});

test('mount opens the app or explains the broken link', () => {
  const el = () => ({ hidden: false, href: '#', textContent: '' });
  const doc = (els) => ({ getElementById: (id) => els[id] });
  const ok = { open: el(), message: el() };
  const location = { search, href: 'https://x/' };
  mount(doc(ok), location);
  assert.equal(location.href, appLink(search));
  assert.equal(ok.open.href, appLink(search));
  const bad = { open: el(), message: el() };
  mount(doc(bad), { search: '?teamId=p-x' });
  assert.equal(bad.open.hidden, true);
  assert.match(bad.message.textContent, /unvollständig/);
});
