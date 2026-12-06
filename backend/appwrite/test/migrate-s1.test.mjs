import { test } from 'node:test';
import assert from 'node:assert/strict';
import { migrate } from '../deploy/migrate-s1/migrate.js';
import { rowPermissions, TABLES } from '../functions/merge-row/src/merge.js';

const conflict = () => Object.assign(new Error('exists'), { code: 409 });

function fakeSdk() {
  const tables = Object.fromEntries(Object.keys(TABLES).map((t) => [t, []]));
  const files = { photos: [], pdfs: [] };
  const teams = new Map();
  const page = (list, { limit, after }) => {
    const from = after ? list.findIndex((x) => x.$id === after) + 1 : 0;
    return list.slice(from, from + limit);
  };
  return {
    tables,
    files,
    teams,
    async listRows(table, { projectId, ...rest }) {
      return page(tables[table].filter((r) => !projectId || r.projectId === projectId), rest);
    },
    async updateRowPermissions(table, rowId, permissions) {
      tables[table].find((r) => r.$id === rowId).$permissions = permissions;
    },
    async createTeam(teamId, name) {
      if (teams.has(teamId)) return false;
      teams.set(teamId, { name, members: {} });
      return true;
    },
    async addMember(teamId, userId, roles) {
      const t = teams.get(teamId);
      if (t.members[userId]) return false;
      t.members[userId] = roles;
      return true;
    },
    async listFiles(bucket, { namePrefix, ...rest }) {
      return page(files[bucket].filter((f) => f.name.startsWith(namePrefix)), rest);
    },
    async updateFilePermissions(bucket, fileId, permissions) {
      files[bucket].find((f) => f.$id === fileId).$permissions = permissions;
    },
  };
}

function seed(sdk) {
  const old = ['read("team:bauherr")'];
  sdk.tables.projects.push({ $id: 'A', projectId: 'A', address: 'Musterweg 12', $permissions: old });
  sdk.tables.projects.push({ $id: 'B', projectId: 'B', address: '', $permissions: old });
  sdk.tables.members.push(
    { $id: 'm1', projectId: 'A', userId: 'u1', role: 'bauherr', $permissions: old },
    { $id: 'm2', projectId: 'A', userId: 'u2', role: 'handwerker', $permissions: old },
    { $id: 'm3', projectId: 'A', userId: 'u3', role: 'architekt', deleted: true, $permissions: old },
    { $id: 'm4', projectId: 'B', userId: 'u2', role: 'nobody', $permissions: old },
  );
  for (let i = 0; i < 230; i++) sdk.tables.steps.push({ $id: `s${i}`, projectId: i % 2 ? 'A' : 'B', $permissions: old });
  sdk.tables.offers.push({ $id: 'o1', projectId: 'A', $permissions: old });
  sdk.tables.offers.push({ $id: 'orphan', projectId: 'gone', $permissions: old });
  sdk.files.photos.push({ $id: 'f1', name: 'A/photos/1.jpg', $permissions: [] }, { $id: 'f2', name: 'AB/photos/2.jpg', $permissions: [] });
  sdk.files.pdfs.push({ $id: 'f3', name: 'B/documents/3.pdf', $permissions: [] });
}

test('gives every project its team, members and permissions', async () => {
  const sdk = fakeSdk();
  seed(sdk);
  const done = await migrate(sdk);
  assert.deepEqual(done, { projects: 2, skipped: [], teams: 2, memberships: 2, rows: 2 + 4 + 230 + 1, files: 2 });
  assert.deepEqual(sdk.teams.get('p-A'), { name: 'Musterweg 12', members: { u1: ['owner', 'bauherr'], u2: ['handwerker'] } });
  assert.deepEqual(sdk.teams.get('p-B'), { name: 'B', members: {} });
  assert.deepEqual(sdk.tables.steps.find((r) => r.$id === 's1').$permissions, rowPermissions('steps', 'A'));
  assert.deepEqual(sdk.tables.projects[1].$permissions, rowPermissions('projects', 'B'));
  assert.deepEqual(sdk.tables.offers.find((r) => r.$id === 'orphan').$permissions, ['read("team:bauherr")'], 'rows without a project stay as they are');
  assert.deepEqual(sdk.files.photos.map((f) => f.$permissions), [['read("team:p-A")'], []]);
  assert.deepEqual(sdk.files.pdfs[0].$permissions, ['read("team:p-B")']);
});

test('is idempotent and a dry run writes nothing', async () => {
  const dry = fakeSdk();
  seed(dry);
  const planned = await migrate(dry, { dryRun: true });
  assert.equal(planned.rows, 237);
  assert.equal(dry.teams.size, 0);
  assert.ok(dry.tables.steps.every((r) => r.$permissions.length === 1));
  const sdk = fakeSdk();
  seed(sdk);
  await migrate(sdk);
  assert.deepEqual(await migrate(sdk), { projects: 2, skipped: [], teams: 0, memberships: 0, rows: 0, files: 0 });
});

test('skips project rows whose id cannot name a team', async () => {
  const sdk = fakeSdk();
  sdk.tables.projects.push({ $id: 'x'.repeat(35), projectId: 'x'.repeat(35), $permissions: [] });
  sdk.tables.projects.push({ $id: 'C', projectId: 'D', $permissions: [] });
  const done = await migrate(sdk);
  assert.deepEqual(done.skipped, ['x'.repeat(35), 'C']);
  assert.equal(sdk.teams.size, 0);
});
