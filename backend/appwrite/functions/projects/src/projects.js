// S1 (R23): one Appwrite team per project. Executed by the apps (POST, body `{ action, ... }`, caller in
// `x-appwrite-user-id`):
//   create  `{ projectId, name? }`  any signed-in user (07.12.2026: a freshly registered account creates its first
//           project): creates the team `p-<projectId>` with the caller as `owner` + `bauherr`, the `projects` row (so
//           `merge-row` accepts writes for the project) and adds the caller to the role team `bauherr` (like `joined`)
//   joined  `{ projectId }`         after accepting an invitation: adds the caller to the role team of their project role
// Invitations themselves are sent by the app (Teams.createMembership as the team owner; Appwrite mails the link).

export const ROLES = ['bauherr', 'architekt', 'handwerker'];
const PROJECT_ID = /^[A-Za-z0-9][A-Za-z0-9._-]{0,33}$/;

export const teamOf = (projectId) => `p-${projectId}`;

/** Same as `merge-row`'s `rowPermissions` for the `projects` table (a test keeps them equal). */
export function projectRowPermissions(projectId) {
  const team = teamOf(projectId);
  return [`read("team:${team}")`, `update("team:${team}/bauherr")`, `update("team:${team}/architekt")`, `delete("team:${team}/bauherr")`];
}

const fail = (status, error) => ({ status, body: { ok: false, error } });

/**
 * `sdk`: `rolesIn(userId, teamId)` -> roles of the confirmed membership (null for none), `createTeam(teamId, name)`
 * (throws `{ code: 409 }` when it exists), `addMember(teamId, userId, roles)` (409 when already a member),
 * `getRow(table, rowId)` -> row or null, `upsertRow(table, rowId, data, permissions)`.
 */
export async function runProjects(sdk, userId, request) {
  const { action, projectId, name } = request ?? {};
  if (!userId) return fail(403, 'forbidden');
  if (typeof projectId !== 'string' || !PROJECT_ID.test(projectId)) return fail(400, 'bad request');
  const team = teamOf(projectId);

  if (action === 'create') {
    const label = typeof name === 'string' && name.trim() ? name.trim().slice(0, 128) : projectId;
    try {
      await sdk.createTeam(team, label);
    } catch (e) {
      if (e?.code !== 409) throw e;
      // A retry of the same create is fine; someone else's project id is not.
      if (!(await sdk.rolesIn(userId, team))?.includes('owner')) return fail(409, 'project exists');
    }
    await ignoreConflict(sdk.addMember(team, userId, ['owner', 'bauherr']));
    await ignoreConflict(sdk.addMember('bauherr', userId, []));
    if (!(await sdk.getRow('projects', projectId))) {
      await sdk.upsertRow('projects', projectId, { projectId, sortKey: 0, stamps: '{}', deleted: false }, projectRowPermissions(projectId));
    }
    return { status: 200, body: { ok: true, teamId: team } };
  }

  if (action === 'joined') {
    const role = (await sdk.rolesIn(userId, team))?.find((r) => ROLES.includes(r));
    if (!role) return fail(403, 'forbidden');
    await ignoreConflict(sdk.addMember(role, userId, []));
    return { status: 200, body: { ok: true, role } };
  }

  return fail(400, 'bad request');
}

async function ignoreConflict(promise) {
  try {
    await promise;
  } catch (e) {
    if (e?.code !== 409) throw e;
  }
}
