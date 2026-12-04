import { test } from 'node:test';
import assert from 'node:assert/strict';
import { composeMail, firmUserId, KINDS, messageIdFor, runFirmMail } from '../functions/firm-mail/src/mail.js';

const firm = { $id: 'firm-weber', name: 'Fensterbau Weber GmbH', email: 'weber@example.com' };
const defect = { $id: 'defect-window-f2', title: 'Drehstellung: Flügel bleibt nicht stehen', deadlineLabel: 'Frist 15.01.2027' };
const offer = { $id: 'offer-wagner', price: '9.850 €' };
const project = { $id: 'musterweg-12', address: 'Musterweg 12' };
const out = (id, kind, extra = {}) => ({ $id: id, projectId: 'musterweg-12', kind, refId: kind === 'defect-reminder' ? defect.$id : offer.$id, firmId: firm.$id, createdBy: 'u1', ...extra });

function fakeSdk({ rows = {}, emailErrors = {} } = {}) {
  const all = { 'firms/firm-weber': firm, 'defects/defect-window-f2': defect, 'offers/offer-wagner': offer, 'projects/musterweg-12': project, ...rows };
  const emails = [];
  const marks = [];
  const users = {};
  return {
    emails, marks, users,
    async getRow(table, id) { return all[`${table}/${id}`] ?? null; },
    async ensureMailUser(userId, email, name) { users[userId] = { email, name }; },
    async createEmail(msg) {
      if (emailErrors[msg.messageId]) throw emailErrors[msg.messageId];
      emails.push(msg);
    },
    async markRow(rowId, data) { marks.push({ rowId, ...data }); },
  };
}
const NOW = new Date('2026-12-18T09:00:00Z');

test('ids are deterministic and fit Appwrite (36 chars, [a-z0-9-])', () => {
  assert.match(messageIdFor('og_1'), /^[a-z0-9]{36}$/);
  assert.equal(messageIdFor('og_1'), messageIdFor('og_1'));
  assert.notEqual(messageIdFor('og_1'), messageIdFor('og_2'));
  assert.match(firmUserId('firm-weber'), /^firm-[0-9a-f]{31}$/);
});

test('each kind has a subject and a body naming the firm and the subject matter', () => {
  for (const kind of KINDS) {
    const mail = composeMail(kind, firm, kind === 'defect-reminder' ? defect : offer, project);
    assert.ok(mail.subject.length > 0, kind);
    assert.ok(mail.content.startsWith('Guten Tag Fensterbau Weber GmbH,'), kind);
    assert.ok(mail.content.includes('Musterweg 12'), kind);
  }
  assert.ok(composeMail('defect-reminder', firm, defect, project).content.includes('„Drehstellung: Flügel bleibt nicht stehen“'));
  assert.ok(composeMail('defect-reminder', firm, defect, project).content.includes('Frist 15.01.2027'));
  assert.ok(composeMail('award', firm, offer, project).content.includes('9.850 €'));
  assert.equal(composeMail('spam', firm, offer, project), null);
});

test('a reminder goes to the firm user once and stamps sentAt', async () => {
  const sdk = fakeSdk();
  assert.deepEqual(await runFirmMail(sdk, out('og_1', 'defect-reminder'), NOW), { outcome: 'sent' });
  assert.equal(sdk.emails.length, 1);
  assert.deepEqual(sdk.emails[0].users, [firmUserId('firm-weber')]);
  assert.equal(sdk.emails[0].messageId, messageIdFor('og_1'));
  assert.deepEqual(sdk.users[firmUserId('firm-weber')], { email: 'weber@example.com', name: 'Fensterbau Weber GmbH' });
  assert.deepEqual(sdk.marks, [{ rowId: 'og_1', sentAt: '2026-12-18T09:00:00.000Z', error: null }]);
});

test('idempotent per row: a sent row is skipped, a known message id counts as duplicate', async () => {
  const sdk = fakeSdk({ emailErrors: { [messageIdFor('og_2')]: Object.assign(new Error('exists'), { code: 409 }) } });
  assert.deepEqual(await runFirmMail(sdk, out('og_1', 'award', { sentAt: '2026-12-18T08:00:00Z' }), NOW), { outcome: 'skipped:sent' });
  assert.deepEqual(await runFirmMail(sdk, out('og_2', 'award'), NOW), { outcome: 'duplicate' });
  assert.equal(sdk.emails.length, 0);
  assert.equal(sdk.marks.length, 1);
  const broken = fakeSdk({ emailErrors: { [messageIdFor('og_3')]: Object.assign(new Error('boom'), { code: 500 }) } });
  await assert.rejects(runFirmMail(broken, out('og_3', 'award'), NOW), /boom/);
  assert.equal(broken.marks.length, 0);
});

test('without a firm address nothing is sent and the reason is recorded once', async () => {
  const sdk = fakeSdk({ rows: { 'firms/firm-weber': { ...firm, email: '' } } });
  assert.deepEqual(await runFirmMail(sdk, out('og_1', 'offer-reminder'), NOW), { outcome: 'skipped:no-email' });
  assert.deepEqual(await runFirmMail(sdk, out('og_1', 'offer-reminder', { error: 'no-email' }), NOW), { outcome: 'skipped:no-email' });
  assert.deepEqual(sdk.marks, [{ rowId: 'og_1', error: 'no-email' }]);
  assert.equal(sdk.emails.length, 0);
  assert.deepEqual(await runFirmMail(sdk, out('og_2', 'award', { firmId: 'nobody' }), NOW), { outcome: 'skipped:no-firm' });
  assert.deepEqual(await runFirmMail(fakeSdk(), out('og_3', 'award', { refId: 'gone' }), NOW), { outcome: 'skipped:no-ref' });
  assert.deepEqual(await runFirmMail(sdk, out('og_4', 'award', { deleted: true }), NOW), { outcome: 'skipped:deleted' });
  assert.deepEqual(await runFirmMail(sdk, out('og_5', 'spam'), NOW), { outcome: 'skipped:kind' });
});
