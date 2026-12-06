import { test } from 'node:test';
import assert from 'node:assert/strict';
import { runAccount } from '../functions/account/src/account.js';

const missing = () => Object.assign(new Error('missing'), { code: 404 });

function fakeSdk() {
  const log = [];
  const teams = {
    'p-alone': [{ userId: 'u1', roles: ['owner', 'bauherr'], confirm: true }, { userId: 'u2', roles: ['handwerker'], confirm: true }],
    'p-shared': [{ userId: 'u1', roles: ['owner', 'bauherr'], confirm: true }, { userId: 'u3', roles: ['bauherr'], confirm: true }],
    'p-guest': [{ userId: 'u4', roles: ['owner', 'bauherr'], confirm: true }, { userId: 'u1', roles: ['architekt'], confirm: true }],
  };
  return {
    log,
    async membershipsOf(userId) {
      return [
        { teamId: 'bauherr', membershipId: 'm0', roles: [], confirm: true },
        ...Object.entries(teams).flatMap(([teamId, members]) =>
          members.filter((m) => m.userId === userId).map((m) => ({ teamId, membershipId: `m-${teamId}`, roles: m.roles, confirm: true }))),
      ];
    },
    async teamMembers(teamId) { return teams[teamId] ?? []; },
    async deleteRow(table, rowId) { log.push(['deleteRow', table, rowId]); },
    async deleteMembership(teamId, membershipId) { log.push(['deleteMembership', teamId, membershipId]); },
    async deleteFile(bucket, fileId) { log.push(['deleteFile', bucket, fileId]); throw missing(); },
    async deleteUser(userId) { log.push(['deleteUser', userId]); },
  };
}

test('deletes the projects the user manages alone, leaves the others, then the account', async () => {
  const sdk = fakeSdk();
  const res = await runAccount(sdk, 'u1', { action: 'delete' });
  assert.deepEqual(res, { status: 200, body: { ok: true, deletedProjects: ['alone'], leftProjects: ['shared', 'guest'] } });
  assert.deepEqual(sdk.log, [
    ['deleteRow', 'projects', 'alone'],
    ['deleteMembership', 'p-shared', 'm-p-shared'],
    ['deleteMembership', 'p-guest', 'm-p-guest'],
    ['deleteFile', 'avatars', 'u1'],
    ['deleteUser', 'u1'],
  ]);
});

test('refuses without a caller or the delete action', async () => {
  const sdk = fakeSdk();
  assert.equal((await runAccount(sdk, undefined, { action: 'delete' })).status, 403);
  assert.equal((await runAccount(sdk, 'u1', { action: 'nope' })).status, 400);
  assert.equal((await runAccount(sdk, 'u1', null)).status, 400);
  assert.deepEqual(sdk.log, []);
});

test('other errors are not swallowed', async () => {
  const sdk = fakeSdk();
  sdk.deleteRow = async () => { throw Object.assign(new Error('down'), { code: 500 }); };
  await assert.rejects(runAccount(sdk, 'u1', { action: 'delete' }), /down/);
});
