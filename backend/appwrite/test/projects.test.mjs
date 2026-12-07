import { test } from 'node:test';
import assert from 'node:assert/strict';
import { projectRowPermissions, runProjects, teamOf } from '../functions/projects/src/projects.js';
import { rowPermissions, teamOf as mergeTeamOf } from '../functions/merge-row/src/merge.js';

const conflict = () => Object.assign(new Error('exists'), { code: 409 });

// memberships: { userId: { teamId: roles } }; u1 is in the role team bauherr, u2 in handwerker.
function fakeSdk(memberships = { u1: { bauherr: [] }, u2: { handwerker: [] } }) {
  const teams = new Set(Object.values(memberships).flatMap((m) => Object.keys(m)));
  const rows = {};
  const log = [];
  return {
    memberships,
    rows,
    log,
    async rolesIn(userId, teamId) { return memberships[userId]?.[teamId] ?? null; },
    async createTeam(teamId, name) {
      log.push(['createTeam', teamId, name]);
      if (teams.has(teamId)) throw conflict();
      teams.add(teamId);
    },
    async addMember(teamId, userId, roles) {
      log.push(['addMember', teamId, userId, roles]);
      if (memberships[userId]?.[teamId]) throw conflict();
      (memberships[userId] ??= {})[teamId] = roles;
    },
    async getRow(table, id) { return rows[`${table}/${id}`] ?? null; },
    async upsertRow(table, id, data, permissions) { log.push(['upsertRow', table, id]); rows[`${table}/${id}`] = { ...data, $permissions: permissions }; },
  };
}

test('the team id and the project row permissions match merge-row', () => {
  assert.equal(teamOf('musterweg-12'), mergeTeamOf('musterweg-12'));
  assert.deepEqual(projectRowPermissions('x'), rowPermissions('projects', 'x'));
});

test('create: a bauherr gets the team as owner and the project row; a retry is fine', async () => {
  const sdk = fakeSdk();
  const res = await runProjects(sdk, 'u1', { action: 'create', projectId: 'neubau-7', name: ' Lindenweg 3 ' });
  assert.deepEqual(res, { status: 200, body: { ok: true, teamId: 'p-neubau-7' } });
  assert.deepEqual(sdk.memberships.u1['p-neubau-7'], ['owner', 'bauherr']);
  assert.deepEqual(sdk.log[0], ['createTeam', 'p-neubau-7', 'Lindenweg 3']);
  const row = sdk.rows['projects/neubau-7'];
  assert.deepEqual([row.projectId, row.sortKey, row.stamps, row.deleted], ['neubau-7', 0, '{}', false]);
  assert.deepEqual(row.$permissions, rowPermissions('projects', 'neubau-7'));
  assert.equal((await runProjects(sdk, 'u1', { action: 'create', projectId: 'neubau-7' })).status, 200);
  assert.equal(sdk.log.filter(([k]) => k === 'upsertRow').length, 1, 'the existing row is not overwritten');
});

test('create: any signed-in user, who becomes bauherr of the new project and joins the role team', async () => {
  const sdk = fakeSdk({ u3: {} });
  const res = await runProjects(sdk, 'u3', { action: 'create', projectId: 'erstes-haus' });
  assert.equal(res.status, 200);
  assert.deepEqual(sdk.memberships.u3['p-erstes-haus'], ['owner', 'bauherr']);
  assert.deepEqual(sdk.memberships.u3.bauherr, []);
});

test('create: signed in only, never a foreign project id, only valid ids', async () => {
  const sdk = fakeSdk();
  assert.equal((await runProjects(sdk, undefined, { action: 'create', projectId: 'neubau-7' })).status, 403);
  sdk.memberships.u9 = { 'p-taken': ['owner', 'bauherr'] };
  await sdk.createTeam('p-taken', 'x');
  assert.equal((await runProjects(sdk, 'u1', { action: 'create', projectId: 'taken' })).status, 409);
  assert.equal(sdk.memberships.u1['p-taken'], undefined);
  for (const projectId of ['', '../x', 'a'.repeat(35), 7]) {
    assert.equal((await runProjects(sdk, 'u1', { action: 'create', projectId })).status, 400, String(projectId));
  }
  assert.equal((await runProjects(sdk, 'u1', { action: 'nope', projectId: 'x' })).status, 400);
  assert.deepEqual(Object.keys(sdk.rows), []);
});

test('joined: an accepted member enters the role team of their project role', async () => {
  const sdk = fakeSdk({ u1: { bauherr: [], 'p-a': ['owner', 'bauherr'] }, u5: { 'p-a': ['architekt'] }, u6: { 'p-a': ['owner'] } });
  assert.deepEqual(await runProjects(sdk, 'u5', { action: 'joined', projectId: 'a' }), { status: 200, body: { ok: true, role: 'architekt' } });
  assert.deepEqual(sdk.memberships.u5.architekt, []);
  assert.equal((await runProjects(sdk, 'u5', { action: 'joined', projectId: 'a' })).status, 200, 'already in the role team');
  assert.equal((await runProjects(sdk, 'u1', { action: 'joined', projectId: 'a' })).status, 200);
  assert.equal((await runProjects(sdk, 'u6', { action: 'joined', projectId: 'a' })).status, 403, 'no project role');
  assert.equal((await runProjects(sdk, 'u5', { action: 'joined', projectId: 'b' })).status, 403, 'no member of b');
});

test('other errors are not swallowed', async () => {
  const sdk = fakeSdk();
  sdk.createTeam = async () => { throw Object.assign(new Error('server down'), { code: 500 }); };
  await assert.rejects(runProjects(sdk, 'u1', { action: 'create', projectId: 'x' }), /server down/);
});
