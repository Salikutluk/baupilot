import { test } from 'node:test';
import assert from 'node:assert/strict';
import { composeWelcome, messageIdFor, runWelcome, skipReason } from '../functions/welcome-mail/src/welcome.js';

const user = { $id: 'u-6767f0a1', name: 'Erika Musterfrau', email: 'erika@example.com', passwordUpdate: '2027-01-02T12:00:00.000+00:00' };

function fakeSdk(error) {
  const emails = [];
  return {
    emails,
    async createEmail(msg) {
      if (error) throw error;
      emails.push(msg);
    },
  };
}

test('message id is deterministic and fits Appwrite (36 chars, [a-z0-9])', () => {
  assert.match(messageIdFor(user.$id), /^w[0-9a-f]{35}$/);
  assert.equal(messageIdFor('a'), messageIdFor('a'));
  assert.notEqual(messageIdFor('a'), messageIdFor('b'));
});

test('a registered user gets one mail addressed by first name', async () => {
  const sdk = fakeSdk();
  assert.deepEqual(await runWelcome(sdk, user), { outcome: 'sent' });
  assert.equal(sdk.emails.length, 1);
  const [mail] = sdk.emails;
  assert.deepEqual(mail.users, [user.$id]);
  assert.equal(mail.messageId, messageIdFor(user.$id));
  assert.equal(mail.subject, 'Willkommen bei Baupilot');
  assert.ok(mail.content.startsWith('Hallo Erika,\n\n'));
  assert.match(mail.content, /E-Mail-Adresse/);
});

test('without a name the greeting stays polite', () => {
  assert.ok(composeWelcome({ ...user, name: '  ' }).content.startsWith('Hallo,\n\n'));
});

test('firm mail users, invited users and users without address get nothing', async () => {
  assert.equal(skipReason({ ...user, $id: 'firm-abc' }), 'firm');
  assert.equal(skipReason({ ...user, passwordUpdate: '' }), 'invited');
  assert.equal(skipReason({ ...user, email: '' }), 'no-email');
  assert.equal(skipReason(null), 'no-user');
  assert.equal(skipReason(user), null);
  const sdk = fakeSdk();
  assert.deepEqual(await runWelcome(sdk, { ...user, $id: 'firm-abc' }), { outcome: 'skipped:firm' });
  assert.equal(sdk.emails.length, 0);
});

test('a second run for the same user is a duplicate, other errors bubble', async () => {
  assert.deepEqual(await runWelcome(fakeSdk({ code: 409 }), user), { outcome: 'duplicate' });
  await assert.rejects(runWelcome(fakeSdk(Object.assign(new Error('smtp down'), { code: 500 })), user), /smtp down/);
});
