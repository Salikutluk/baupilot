// S1 migration (R23): gives every existing project its team `p-<projectId>` and every row and file of the project the
// team's permissions. Idempotent; run it before and once more after the deploy that turns on row security (README).
import { ROLES, teamOf } from '../../functions/projects/src/projects.js';
import { rowPermissions, TABLES, validProjectId } from '../../functions/merge-row/src/merge.js';

const PAGE = 100;
const BUCKETS = ['photos', 'pdfs'];
const same = (a = [], b = []) => a.length === b.length && [...a].sort().every((v, i) => v === [...b].sort()[i]);

async function all(list) {
  const out = [];
  let after;
  for (;;) {
    const page = await list({ limit: PAGE, after });
    out.push(...page);
    if (page.length < PAGE) return out;
    after = page[page.length - 1].$id;
  }
}

/**
 * `sdk`: `listRows(table, { projectId?, limit, after })` -> rows, `updateRowPermissions(table, rowId, permissions)`,
 * `createTeam(teamId, name)` -> false when it exists (409), `addMember(teamId, userId, roles)` -> false when already a
 * member, `listFiles(bucket, { namePrefix, limit, after })` -> files, `updateFilePermissions(bucket, fileId, permissions)`.
 * With `dryRun` nothing is written. Returns the counts of what was (or would be) changed.
 */
export async function migrate(sdk, { dryRun = false, log = () => {} } = {}) {
  const done = { projects: 0, skipped: [], teams: 0, memberships: 0, rows: 0, files: 0 };
  const projects = await all((page) => sdk.listRows('projects', page));
  for (const project of projects) {
    const projectId = project.$id;
    if (!validProjectId(projectId) || project.projectId !== projectId) {
      done.skipped.push(projectId);
      log(`skip ${projectId}: no valid project id`);
      continue;
    }
    done.projects += 1;
    const team = teamOf(projectId);
    if (dryRun || (await sdk.createTeam(team, project.address || projectId))) done.teams += 1;

    const members = await all((page) => sdk.listRows('members', { ...page, projectId }));
    for (const m of members) {
      if (m.deleted || !m.userId || !ROLES.includes(m.role)) continue;
      // A bauherr becomes team owner, so they can invite (Appwrite lets only owners invite).
      const roles = m.role === 'bauherr' ? ['owner', 'bauherr'] : [m.role];
      if (dryRun || (await sdk.addMember(team, m.userId, roles))) done.memberships += 1;
    }

    for (const table of Object.keys(TABLES)) {
      const wanted = rowPermissions(table, projectId);
      for (const row of await all((page) => sdk.listRows(table, { ...page, projectId }))) {
        if (same(row.$permissions, wanted)) continue;
        if (!dryRun) await sdk.updateRowPermissions(table, row.$id, wanted);
        done.rows += 1;
      }
    }

    const fileRead = [`read("team:${team}")`];
    for (const bucket of BUCKETS) {
      for (const file of await all((page) => sdk.listFiles(bucket, { ...page, namePrefix: `${projectId}/` }))) {
        if (same(file.$permissions, fileRead)) continue;
        if (!dryRun) await sdk.updateFilePermissions(bucket, file.$id, fileRead);
        done.files += 1;
      }
    }
    log(`${projectId}: team ${team}, ${members.length} member rows`);
  }
  return done;
}
