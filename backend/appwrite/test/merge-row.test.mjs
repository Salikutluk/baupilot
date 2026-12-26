import { test } from 'node:test';
import assert from 'node:assert/strict';
import { canonical, mayWrite, mergeRows, rowPermissions, runMerge, TABLES, teamOf, validProjectId, validRowId } from '../functions/merge-row/src/merge.js';

const st = (o) => JSON.stringify(o);
const row = (fields, stamps, extra = {}) => ({ projectId: 'p1', sortKey: 0, deleted: false, ...fields, stamps: st(stamps), ...extra });

test('the newer stamp wins per field, the other fields are kept', () => {
  const a = row({ status: 'ok', values: '{"x":1}' }, { status: { at: 5, by: 'A' }, values: { at: 9, by: 'A' } });
  const b = row({ status: 'defect', values: '{"x":2}' }, { status: { at: 7, by: 'B' }, values: { at: 3, by: 'B' } });
  const m = mergeRows(a, b);
  assert.equal(m.status, 'defect');
  assert.equal(m.values, '{"x":1}');
  assert.deepEqual(JSON.parse(m.stamps), { status: { at: 7, by: 'B' }, values: { at: 9, by: 'A' } });
});

test('equal `at`: the greater device id wins; equal stamp: the greater canonical value wins', () => {
  const a = row({ title: 'a' }, { title: { at: 5, by: 'A' } });
  const b = row({ title: 'b' }, { title: { at: 5, by: 'B' } });
  assert.equal(mergeRows(a, b).title, 'b');
  const c = row({ title: 'z' }, { title: { at: 5, by: 'A' } });
  assert.equal(mergeRows(a, c).title, 'z');
  assert.equal(mergeRows(c, a).title, 'z');
});

test('deleted is a field: a later tombstone wins, a later write revives', () => {
  const live = row({ title: 't' }, { title: { at: 1, by: 'A' } });
  const gone = row({}, { deleted: { at: 2, by: 'B' } }, { deleted: true });
  assert.equal(mergeRows(live, gone).deleted, true);
  const back = row({ title: 'u' }, { title: { at: 3, by: 'A' }, deleted: { at: 3, by: 'A' } }, { deleted: false });
  assert.equal(mergeRows(mergeRows(live, gone), back).deleted, false);
});

test('merge is commutative, idempotent and associative', () => {
  const a = row({ title: 'a', status: 'ok' }, { title: { at: 4, by: 'A' }, status: { at: 1, by: 'A' } }, { sortKey: 3 });
  const b = row({ title: 'b', urgency: 'late' }, { title: { at: 4, by: 'A' }, urgency: { at: 2, by: 'B' } }, { sortKey: 2 });
  const c = row({ status: 'defect' }, { status: { at: 6, by: 'C' }, deleted: { at: 1, by: 'C' } });
  assert.deepEqual(mergeRows(a, b), mergeRows(b, a));
  assert.deepEqual(mergeRows(a, a), mergeRows(a, null));
  assert.deepEqual(mergeRows(mergeRows(a, b), b), mergeRows(a, b));
  assert.deepEqual(mergeRows(mergeRows(a, b), c), mergeRows(a, mergeRows(b, c)));
  assert.equal(mergeRows(a, b).sortKey, 2);
});

test('Appwrite system attributes are not written back; garbage stamps count as none', () => {
  const stored = { ...row({ title: 'old' }, { title: { at: 1, by: 'A' } }), $id: 'x', $createdAt: 'now', $permissions: [] };
  const incoming = row({ title: 'new' }, { title: { at: 2, by: 'B' } });
  const m = mergeRows(stored, incoming);
  assert.ok(Object.keys(m).every((k) => !k.startsWith('$')));
  assert.equal(m.title, 'new');
  assert.equal(mergeRows(row({ title: 'x' }, {}), { ...row({ title: 'y' }, {}), stamps: 'not json' }).title, 'y');
});

test('canonical JSON sorts keys and puts absent first', () => {
  assert.equal(canonical({ b: 1, a: [true, 'x'] }), '{"a":[true,"x"],"b":1}');
  assert.equal(canonical(undefined), '');
  assert.ok(canonical('a') > canonical(undefined));
});

test('rights mirror the table permissions; row ids are Appwrite ids', () => {
  assert.equal(mayWrite('steps', ['handwerker']), true);
  assert.equal(mayWrite('offers', ['handwerker']), false);
  assert.equal(mayWrite('offers', ['architekt']), true);
  assert.equal(mayWrite('firms', ['bauherr']), true);
  assert.equal(mayWrite('outgoing', ['handwerker']), true);
  assert.equal(mayWrite('nope', ['bauherr']), false);
  assert.equal(Object.keys(TABLES).length, 19);
  assert.equal(mayWrite('expenses', ['handwerker']), false);
  assert.equal(mayWrite('expenses', ['bauherr']), true);
  assert.equal(mayWrite('templates', ['handwerker']), true);
  assert.ok(validRowId('st_' + 'a'.repeat(32)));
  assert.ok(!validRowId('../x'));
  assert.ok(!validRowId('a'.repeat(37)));
});

// u1 bauherr and u2 handwerker in project p1, u3 architekt in p2 only; the project rows p1 and p2 exist.
function fakeSdk(rows = {}, teams = { u1: { 'p-p1': ['owner', 'bauherr'] }, u2: { 'p-p1': ['handwerker'] }, u3: { 'p-p2': ['architekt'] } }) {
  const writes = [];
  const store = { 'projects/p1': row({}, {}), 'projects/p2': row({}, {}, { projectId: 'p2' }), ...rows };
  return {
    writes,
    async rolesIn(userId, teamId) { return teams[userId]?.[teamId] ?? null; },
    async getRow(table, id) { return store[`${table}/${id}`] ?? null; },
    async upsertRow(table, id, data, permissions) { writes.push({ table, id, data, permissions }); store[`${table}/${id}`] = data; },
  };
}

test('runMerge writes the merged row with the project team permissions and returns it', async () => {
  const stored = row({ status: 'ok' }, { status: { at: 9, by: 'A' } });
  const sdk = fakeSdk({ 'steps/s1': stored });
  const incoming = row({ status: 'defect', values: '{}' }, { status: { at: 5, by: 'B' }, values: { at: 5, by: 'B' } });
  const { status, body } = await runMerge(sdk, 'u2', { table: 'steps', rowId: 's1', row: incoming });
  assert.equal(status, 200);
  assert.equal(body.row.status, 'ok');
  assert.equal(body.row.values, '{}');
  assert.deepEqual(sdk.writes.map((w) => w.id), ['s1']);
  assert.deepEqual(sdk.writes[0].permissions, rowPermissions('steps', 'p1'));
});

test('runMerge refuses bad requests, missing rights and a project change', async () => {
  const sdk = fakeSdk({ 'steps/s1': row({}, {}, { projectId: 'p1' }) });
  const ok = row({}, {});
  assert.equal((await runMerge(sdk, 'u1', { table: 'nope', rowId: 's1', row: ok })).status, 400);
  assert.equal((await runMerge(sdk, 'u1', { table: 'steps', rowId: '../x', row: ok })).status, 400);
  assert.equal((await runMerge(sdk, 'u1', { table: 'steps', rowId: 's1', row: [] })).status, 400);
  assert.equal((await runMerge(sdk, undefined, { table: 'steps', rowId: 's1', row: ok })).status, 403);
  assert.equal((await runMerge(sdk, 'u2', { table: 'offers', rowId: 'o1', row: ok })).status, 403);
  assert.equal((await runMerge(sdk, 'u1', { table: 'steps', rowId: 's1', row: { ...ok, projectId: 'p2' } })).status, 409, 'a row never moves');
  assert.equal(sdk.writes.length, 0);
});

test('S1: rows are isolated per project team', async () => {
  const sdk = fakeSdk({ 'steps/s1': row({}, {}, { projectId: 'p1' }) });
  const ok = row({}, {});
  // u3 (p2 only) can neither write p1's row nor claim it for p2: the stored row's project decides, no 409 leaks it.
  assert.equal((await runMerge(sdk, 'u3', { table: 'steps', rowId: 's1', row: ok })).status, 403);
  assert.equal((await runMerge(sdk, 'u3', { table: 'steps', rowId: 's1', row: { ...ok, projectId: 'p2' } })).status, 403);
  assert.equal((await runMerge(sdk, 'u3', { table: 'steps', rowId: 's2', row: { ...ok, projectId: 'p1' } })).status, 403);
  // A member moving a row to another project is a conflict.
  const both = fakeSdk({ 'steps/s1': row({}, {}, { projectId: 'p1' }) }, { u1: { 'p-p1': ['bauherr'], 'p-p2': ['bauherr'] } });
  assert.equal((await runMerge(both, 'u1', { table: 'steps', rowId: 's1', row: { ...ok, projectId: 'p2' } })).status, 409);
  // u3 writes its own project.
  assert.equal((await runMerge(sdk, 'u3', { table: 'offers', rowId: 'o1', row: { ...ok, projectId: 'p2' } })).status, 200);
  assert.deepEqual(sdk.writes.map((w) => [w.table, w.id, w.permissions[0]]), [['offers', 'o1', 'read("team:p-p2")']]);
});

test('S1: projects come from the projects function only', async () => {
  const sdk = fakeSdk({}, { u1: { 'p-p9': ['owner', 'bauherr'] } });
  const p9 = row({ address: 'x' }, {}, { projectId: 'p9' });
  // Even an owner of a (self-made) team p-p9 cannot create the project row or write into a project without it.
  assert.deepEqual((await runMerge(sdk, 'u1', { table: 'projects', rowId: 'p9', row: p9 })).body.error, 'no project');
  assert.deepEqual((await runMerge(sdk, 'u1', { table: 'steps', rowId: 's9', row: p9 })).body.error, 'no project');
  // The project row id is the project id.
  const owner = fakeSdk();
  assert.equal((await runMerge(owner, 'u1', { table: 'projects', rowId: 'p3', row: row({}, {}) })).status, 400);
  assert.equal((await runMerge(owner, 'u1', { table: 'projects', rowId: 'p1', row: row({ address: 'Weg 1' }, { address: { at: 1, by: 'A' } }) })).status, 200);
  assert.deepEqual(owner.writes[0].permissions, rowPermissions('projects', 'p1'));
  assert.equal(sdk.writes.length, 0);
});

test('row permissions: the team reads, the writing roles update, bauherr deletes the project', () => {
  assert.equal(teamOf('musterweg-12'), 'p-musterweg-12');
  assert.ok(validProjectId('a'.repeat(34)));
  assert.ok(!validProjectId('a'.repeat(35)), 'the team id would exceed 36 characters');
  assert.ok(!validProjectId(''));
  assert.deepEqual(rowPermissions('steps', 'x'), ['read("team:p-x")', 'update("team:p-x/bauherr")', 'update("team:p-x/architekt")', 'update("team:p-x/handwerker")']);
  assert.deepEqual(rowPermissions('offers', 'x'), ['read("team:p-x")', 'update("team:p-x/bauherr")', 'update("team:p-x/architekt")']);
  // Kosten: the handwerker neither reads nor writes own expenses.
  assert.deepEqual(rowPermissions('budget', 'x'), rowPermissions('expenses', 'x'));
  assert.deepEqual(rowPermissions('payments', 'x'), rowPermissions('expenses', 'x'));
  assert.deepEqual(rowPermissions('funding', 'x'), rowPermissions('expenses', 'x'));
  assert.deepEqual(rowPermissions('expenses', 'x'), ['read("team:p-x/bauherr")', 'read("team:p-x/architekt")', 'update("team:p-x/bauherr")', 'update("team:p-x/architekt")']);
  assert.deepEqual(rowPermissions('projects', 'x'), ['read("team:p-x")', 'update("team:p-x/bauherr")', 'update("team:p-x/architekt")', 'delete("team:p-x/bauherr")']);
});
