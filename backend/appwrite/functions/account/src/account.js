// M10 (A-P2, approved 06.12.2026): „Konto löschen“. Executed by the app (POST `{ action: "delete" }`, caller in
// `x-appwrite-user-id`). Projects the caller manages alone (owner, no other bauherr or owner in the team) are deleted
// with their `projects` row (`project-cleanup` then removes rows, files and the team); from every other project the
// caller only leaves. Then the profile picture and the account go.

const PROJECT_TEAM = /^p-/;
const LEADS = ['owner', 'bauherr'];

/**
 * `sdk`: `membershipsOf(userId)` -> [{ teamId, membershipId, roles, confirm }], `teamMembers(teamId)` -> [{ userId, roles,
 * confirm }], `deleteRow(table, rowId)` (404 is fine), `deleteMembership(teamId, membershipId)`,
 * `deleteFile(bucket, fileId)` (404 is fine), `deleteUser(userId)`.
 */
export async function runAccount(sdk, userId, request) {
  if (!userId) return { status: 403, body: { ok: false, error: 'forbidden' } };
  if (request?.action !== 'delete') return { status: 400, body: { ok: false, error: 'bad request' } };
  const deletedProjects = [];
  const leftProjects = [];
  for (const m of await sdk.membershipsOf(userId)) {
    if (!PROJECT_TEAM.test(m.teamId)) continue;
    const projectId = m.teamId.slice(2);
    const others = (await sdk.teamMembers(m.teamId)).filter((o) => o.userId !== userId && o.confirm);
    const alone = m.roles.includes('owner') && !others.some((o) => o.roles.some((r) => LEADS.includes(r)));
    if (alone) {
      await ignoreMissing(sdk.deleteRow('projects', projectId));
      deletedProjects.push(projectId);
    } else {
      await ignoreMissing(sdk.deleteMembership(m.teamId, m.membershipId));
      leftProjects.push(projectId);
    }
  }
  await ignoreMissing(sdk.deleteFile('avatars', userId));
  await sdk.deleteUser(userId);
  return { status: 200, body: { ok: true, deletedProjects, leftProjects } };
}

async function ignoreMissing(promise) {
  try {
    await promise;
  } catch (e) {
    if (e?.code !== 404) throw e;
  }
}
