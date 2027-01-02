import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const raw = readFileSync(fileURLToPath(new URL('../appwrite.config.json', import.meta.url)), 'utf8');
const config = JSON.parse(raw);

const TABLE_IDS = ['projects', 'members', 'trades', 'offers', 'documents', 'inspections', 'steps', 'defects', 'signatures', 'notifications', 'photos', 'protocols', 'firms', 'outgoing', 'templates', 'expenses', 'budget', 'payments', 'funding'];
const TEAMS = ['bauherr', 'architekt', 'handwerker'];
const MB = 1024 * 1024;
// Appwrite event reference, TablesDB (server 1.8, CLI 13.3): databases.[databaseId].tables.[tableId].rows.[rowId].delete
const PROJECT_DELETE_EVENT = 'databases.baupilot.tables.projects.rows.*.delete';

const table = (id) => config.tables.find((t) => t.$id === id);
const column = (t, key) => t.columns.find((c) => c.key === key);
const perms = (t) => [...t.$permissions].sort();
const team = (right, ...ids) => ids.map((id) => `${right}("team:${id}")`);

test('endpoint is the self-hosted server behind the Cloudflare Tunnel and the project id is fixed', () => {
  assert.equal(new URL(config.endpoint).host, 'api.mybaupilot.app');
  assert.equal(config.endpoint, 'https://api.mybaupilot.app/v1');
  // The deploy pipeline (deploy/deploy.sh) creates the project with exactly this id.
  assert.equal(config.projectId, 'baupilot');
});

test('email/password auth is on', () => {
  assert.equal(config.settings.auth.methods['email-password'], true);
});

test('one database holds exactly the fourteen tables', () => {
  assert.deepEqual(config.tablesDB, [{ $id: 'baupilot', name: 'baupilot', enabled: true }]);
  assert.deepEqual(config.tables.map((t) => t.$id).sort(), [...TABLE_IDS].sort());
  for (const t of config.tables) {
    assert.equal(t.databaseId, 'baupilot', t.$id);
    assert.equal(t.rowSecurity, true, t.$id);
  }
});

test('every table has projectId (indexed), sortKey, stamps and deleted', () => {
  for (const t of config.tables) {
    const keys = t.columns.map((c) => c.key);
    assert.equal(new Set(keys).size, keys.length, `${t.$id}: duplicate column`);
    assert.deepEqual([column(t, 'projectId').type, column(t, 'projectId').size, column(t, 'projectId').required], ['varchar', 64, true], t.$id);
    assert.equal(column(t, 'sortKey').type, 'integer', t.$id);
    assert.equal(column(t, 'stamps').type, 'longtext', t.$id);
    assert.equal(column(t, 'deleted').type, 'boolean', t.$id);
    assert.equal(column(t, 'deleted').default, false, t.$id);
    const idx = t.indexes.find((i) => i.key === 'idx_projectId');
    assert.deepEqual([idx.type, idx.columns], ['key', ['projectId']], t.$id);
  }
});

test('columns follow the CLI 13.3 schema', () => {
  const colKeys = ['key', 'type', 'required', 'array', 'size', 'default', 'min', 'max', 'format', 'elements', 'encrypt'];
  const types = ['varchar', 'longtext', 'integer', 'double', 'boolean'];
  for (const t of config.tables) {
    const indexNames = new Set(t.columns.map((c) => c.key));
    for (const c of t.columns) {
      assert.ok(Object.keys(c).every((k) => colKeys.includes(k)), `${t.$id}.${c.key}: unknown key`);
      assert.ok(types.includes(c.type), `${t.$id}.${c.key}: type ${c.type}`);
      if (c.type === 'varchar') assert.ok(Number.isInteger(c.size) && c.size > 0, `${t.$id}.${c.key}: size`);
      else assert.equal(c.size, undefined, `${t.$id}.${c.key}: size`);
      // CLI 13.3 rejects `required: true` unless `default` is explicitly null.
      if (c.required) assert.equal(c.default, null, `${t.$id}.${c.key}: required needs default null`);
    }
    for (const i of t.indexes) {
      assert.ok(['key', 'unique'].includes(i.type), `${t.$id}.${i.key}`);
      assert.ok(i.columns.every((k) => indexNames.has(k)), `${t.$id}.${i.key}: unknown column`);
    }
  }
});

test('steps and members have the unique index of the plan', () => {
  assert.deepEqual(table('steps').indexes.find((i) => i.type === 'unique').columns, ['projectId', 'stepKey']);
  assert.deepEqual(table('members').indexes.find((i) => i.type === 'unique').columns, ['projectId', 'userId']);
  for (const t of config.tables) {
    if (t.$id !== 'steps' && t.$id !== 'members') assert.equal(t.indexes.some((i) => i.type === 'unique'), false, t.$id);
  }
});

test('the fixture and extra fields of the plan exist with the planned kinds', () => {
  const expected = {
    projects: ['id', 'buildingType', 'address', 'constructionStart', 'moveIn', 'phase', 'unreadNotifications', 'owner', 'name', 'construction', 'basement'],
    trades: ['id', 'name', 'phase', 'window', 'scheduleState', 'askNow', 'weekLabel', 'statusLabel', 'detail', 'startDate', 'endDate', 'acceptanceDate', 'showInSchedule', 'remind', 'offerComparison', 'finalPriceCents', 'finalPriceAt', 'selfPerformed', 'materialEstimateCents', 'optional'],
    offers: ['id', 'tradeId', 'firm', 'price', 'best', 'pending', 'meta', 'documentId', 'state', 'awardedAt', 'firmId', 'analysis'],
    documents: ['id', 'kind', 'tradeId', 'title', 'meta', 'amount', 'due', 'statusLabel', 'viewer', 'fileId', 'fileSha256', 'sizeBytes', 'origin', 'importedAt', 'invoiceNumber', 'invoiceDate', 'invoiceFinal'],
    inspections: ['tradeId', 'name', 'sub', 'status', 'route', 'signedAt', 'protocolId'],
    steps: ['stepKey', 'tradeId', 'status', 'values', 'capturedAt'],
    defects: ['id', 'tradeId', 'trade', 'title', 'deadline', 'deadlineLabel', 'dueLabel', 'urgency', 'meta', 'photos', 'severity', 'description', 'elementId', 'responsible', 'notifyByEmail', 'stepKey', 'origin', 'status', 'resolvedAt', 'resolvedBy', 'resolvedPhotoId'],
    signatures: ['inspectionId', 'role', 'name', 'strokes', 'signedAt'],
    notifications: ['id', 'kind', 'title', 'text', 'when', 'unread', 'target', 'group', 'readAt'],
    photos: ['ownerTable', 'ownerId', 'fileId', 'sha256', 'takenAt', 'bytes'],
    protocols: ['inspectionId', 'fileId', 'fileSha256', 'contentSha256', 'contentJson', 'createdAt'],
    members: ['userId', 'role'],
    firms: ['id', 'name', 'email', 'phone', 'contact', 'tradeId'],
    templates: ['id', 'title', 'text', 'tradeId'],
    expenses: ['id', 'title', 'vendor', 'amountCents', 'date', 'tradeId', 'createdBy', 'documentId'],
    budget: ['ownCents', 'loanCents', 'otherCents'],
    payments: ['id', 'tradeId', 'title', 'percentBp', 'amountCents', 'paidAt', 'createdBy', 'documentId', 'invoiceCents', 'splits', 'dueDate'],
    funding: ['id', 'kind', 'title', 'amountCents', 'committed', 'interestBp', 'drawnCents', 'freeUntil', 'createdBy'],
    outgoing: ['kind', 'refId', 'firmId', 'createdBy', 'sentAt', 'error'],
  };
  for (const id of TABLE_IDS) {
    const keys = table(id).columns.map((c) => c.key).filter((k) => !['projectId', 'sortKey', 'stamps', 'deleted'].includes(k));
    assert.deepEqual(keys.sort(), [...expected[id]].sort(), id);
  }
  assert.equal(column(table('documents'), 'sizeBytes').type, 'integer');
  assert.equal(column(table('protocols'), 'contentJson').type, 'longtext');
  assert.equal(column(table('trades'), 'askNow').type, 'boolean');
  assert.equal(column(table('photos'), 'bytes').type, 'integer');
  // M9: defects default to open; `unread` stays next to `readAt` for old clients.
  assert.equal(column(table('defects'), 'status').default, 'open');
  assert.ok(column(table('notifications'), 'unread'));
});

test('buckets photos, pdfs and avatars', () => {
  assert.deepEqual(config.buckets.map((b) => b.$id).sort(), ['avatars', 'pdfs', 'photos']);
  // M10 (approved 06.12.2026): profile pictures, `<userId>` as file id; the app sets read for signed-in users and
  // update/delete for the owner; any signed-in user may upload.
  const avatars = config.buckets.find((b) => b.$id === 'avatars');
  assert.deepEqual(avatars.allowedFileExtensions, ['jpg', 'jpeg', 'png']);
  assert.equal(avatars.maximumFileSize, 5 * MB);
  assert.deepEqual([avatars.fileSecurity, avatars.encryption, avatars.antivirus], [true, true, true]);
  assert.deepEqual(avatars.$permissions, ['create("users")']);
  const photos = config.buckets.find((b) => b.$id === 'photos');
  const pdfs = config.buckets.find((b) => b.$id === 'pdfs');
  assert.deepEqual(photos.allowedFileExtensions, ['jpg', 'jpeg']);
  assert.equal(photos.maximumFileSize, 20 * MB);
  assert.deepEqual(pdfs.allowedFileExtensions, ['pdf']);
  assert.equal(pdfs.maximumFileSize, 50 * MB);
  for (const b of [photos, pdfs]) {
    assert.equal(b.encryption, true, b.$id);
    assert.equal(b.antivirus, true, b.$id);
    // S1: files carry `read("team:p-<projectId>")` from the uploading app; the bucket only lets the roles upload.
    assert.equal(b.fileSecurity, true, b.$id);
    assert.equal(b.enabled, true, b.$id);
    assert.deepEqual([...b.$permissions].sort(), [...team('create', ...TEAMS)].sort(), b.$id);
  }
});

test('three teams', () => {
  assert.deepEqual(config.teams, [
    { $id: 'bauherr', name: 'Bauherr' },
    { $id: 'architekt', name: 'Architekt' },
    { $id: 'handwerker', name: 'Handwerker' },
  ]);
});

test('functions', () => {
  const reminders = config.functions.find((f) => f.$id === 'deadline-reminders');
  const cleanup = config.functions.find((f) => f.$id === 'project-cleanup');
  const mail = config.functions.find((f) => f.$id === 'firm-mail');
  const merge = config.functions.find((f) => f.$id === 'merge-row');
  const projects = config.functions.find((f) => f.$id === 'projects');
  const account = config.functions.find((f) => f.$id === 'account');
  const analysis = config.functions.find((f) => f.$id === 'offer-analysis');
  const welcome = config.functions.find((f) => f.$id === 'welcome-mail');
  assert.equal(config.functions.length, 8);
  // A new account gets one welcome mail; never started by a client.
  assert.equal(welcome.runtime, 'node-22');
  assert.deepEqual(welcome.events, ['users.*.create']);
  assert.deepEqual(welcome.execute, []);
  assert.deepEqual([...welcome.scopes].sort(), ['messages.write', 'targets.read', 'users.read']);
  assert.equal(welcome.path, 'functions/welcome-mail');
  // M10 „Konto löschen“: any signed-in user deletes their own account.
  assert.deepEqual(account.execute, ['users']);
  assert.deepEqual(account.events, []);
  assert.deepEqual([...account.scopes].sort(), ['files.read', 'files.write', 'rows.read', 'rows.write', 'teams.read', 'teams.write', 'users.read', 'users.write']);
  assert.equal(account.path, 'functions/account');
  assert.equal(reminders.runtime, 'node-22');
  assert.equal(reminders.schedule, '0 6 * * *');
  assert.deepEqual(reminders.execute, []);
  assert.deepEqual(reminders.events, []);
  assert.deepEqual([...reminders.scopes].sort(), ['messages.write', 'rows.read', 'targets.read', 'users.read']);
  assert.equal(reminders.path, 'functions/deadline-reminders');
  assert.equal(cleanup.runtime, 'node-22');
  assert.deepEqual(cleanup.events, [PROJECT_DELETE_EVENT]);
  assert.deepEqual(cleanup.execute, []);
  assert.deepEqual([...cleanup.scopes].sort(), ['files.read', 'files.write', 'rows.read', 'rows.write', 'teams.write']);
  assert.equal(cleanup.path, 'functions/project-cleanup');
  assert.ok(!cleanup.schedule);
  assert.equal(mail.runtime, 'node-22');
  assert.deepEqual(mail.events, ['databases.baupilot.tables.outgoing.rows.*.create', 'databases.baupilot.tables.outgoing.rows.*.update']);
  assert.deepEqual(mail.execute, []);
  assert.deepEqual([...mail.scopes].sort(), ['messages.write', 'rows.read', 'rows.write', 'users.read', 'users.write']);
  assert.equal(mail.path, 'functions/firm-mail');
  assert.equal(merge.runtime, 'node-22');
  assert.deepEqual(merge.events, []);
  assert.deepEqual(merge.execute, TEAMS.map((t) => `team:${t}`));
  assert.deepEqual([...merge.scopes].sort(), ['rows.read', 'rows.write', 'users.read']);
  assert.equal(merge.path, 'functions/merge-row');
  // S1: any signed-in user may call it (an invitee is in no role team yet); the function checks the role itself.
  assert.equal(projects.runtime, 'node-22');
  assert.deepEqual(projects.events, []);
  assert.deepEqual(projects.execute, ['users']);
  assert.deepEqual([...projects.scopes].sort(), ['rows.read', 'rows.write', 'teams.read', 'teams.write', 'users.read']);
  assert.equal(projects.path, 'functions/projects');
  // Reads offer PDFs with Claude; started by offer and document rows, never by a client.
  assert.equal(analysis.runtime, 'node-22');
  assert.deepEqual(analysis.events, [
    'databases.baupilot.tables.offers.rows.*.create', 'databases.baupilot.tables.offers.rows.*.update',
    'databases.baupilot.tables.documents.rows.*.update',
    'databases.baupilot.tables.offers.rows.*.upsert', 'databases.baupilot.tables.documents.rows.*.upsert',
  ]);
  assert.deepEqual(analysis.execute, []);
  assert.deepEqual([...analysis.scopes].sort(), ['files.read', 'rows.read', 'rows.write']);
  assert.equal(analysis.path, 'functions/offer-analysis');
  assert.equal(column(table('offers'), 'analysis').type, 'longtext');
  assert.equal(column(table('trades'), 'offerComparison').type, 'longtext');
});

test('permission matrix (S1): no table rights; rows carry the project team rights set by the functions', () => {
  // Reads and writes are per row (`rowPermissions` in merge-row); clients write only through `merge-row` and `projects`.
  for (const id of TABLE_IDS) assert.deepEqual(perms(table(id)), [], id);
});

test('no vars, secrets or keys anywhere', () => {
  const walk = (node, path) => {
    if (Array.isArray(node)) return node.forEach((v, i) => walk(v, `${path}[${i}]`));
    if (node && typeof node === 'object') {
      for (const [k, v] of Object.entries(node)) {
        assert.ok(!/^vars$|secret|apikey|api_key|password$|token$|privatekey/i.test(k) || k === 'email-password', `${path}.${k}`);
        walk(v, `${path}.${k}`);
      }
      return;
    }
    if (typeof node === 'string') assert.ok(!/standard_[0-9a-f]{16}|BEGIN [A-Z ]*PRIVATE KEY|AIza[0-9A-Za-z_-]{20}/.test(node), path);
  };
  walk(config, '$');
  assert.ok(!/"vars"/.test(raw));
});
