// Server-side field merge (R8): the same rule as the apps' FieldMerge (Android D8): per field the greater stamp
// (at, then by) wins; on an equal stamp the greater canonical JSON wins, an absent value sorts first. `deleted` is a
// field like any other. Rows travel in their stored form: `{ projectId, sortKey, stamps: "<json>", deleted, ...columns }`.

const COMMON = new Set(['projectId', 'sortKey', 'stamps', 'deleted']);
const ROW_ID = /^[A-Za-z0-9][A-Za-z0-9._-]{0,35}$/;

/** Every synced table; `lead` tables are written by bauherr and architekt only. */
export const TABLES = {
  projects: 'lead', trades: 'lead', offers: 'lead', notifications: 'lead', firms: 'lead',
  members: 'all', documents: 'all', inspections: 'all', steps: 'all', defects: 'all',
  signatures: 'all', photos: 'all', protocols: 'all', outgoing: 'all', templates: 'all',
  // Kosten (docs/kosten-endpreis.md): own expenses and the budget, written and read by bauherr and architekt only.
  expenses: 'lead', budget: 'lead',
  // Abschlagszahlungen (docs/abschlagszahlungen.md): installment plan per trade, same rights as expenses.
  payments: 'lead',
  // Finanzierung (docs/finanzierung.md): Geldquellen of the project, same rights as the budget.
  funding: 'lead',
};
const LEADS = ['bauherr', 'architekt'];
/** Kosten (docs/kosten-endpreis.md): tables only bauherr and architekt read. */
const PRIVATE = new Set(['expenses', 'budget', 'payments', 'funding']);
const ALL = ['bauherr', 'architekt', 'handwerker'];
const PROJECT_ID = /^[A-Za-z0-9][A-Za-z0-9._-]{0,33}$/;

/** S1: the Appwrite team of a project (`p-<projectId>`, at most 36 characters). */
export const teamOf = (projectId) => `p-${projectId}`;

export function validProjectId(id) {
  return typeof id === 'string' && PROJECT_ID.test(id);
}

/** Whether a member with `roles` in the project team may write `table`. */
export function mayWrite(table, roles) {
  const who = TABLES[table] === 'lead' ? LEADS : TABLES[table] === 'all' ? ALL : [];
  return roles.some((r) => who.includes(r));
}

/**
 * S1: the row permissions of a project row. Every member of the project team reads; the writing roles update (the
 * apps write through this function, the permissions only matter for direct calls); bauherr deletes the project row.
 */
export function rowPermissions(table, projectId) {
  const team = teamOf(projectId);
  const writers = TABLES[table] === 'lead' ? LEADS : ALL;
  // Kosten: expenses and the budget are not shown to the handwerker, so only the leads read them.
  const readers = PRIVATE.has(table) ? LEADS.map((r) => `read("team:${team}/${r}")`) : [`read("team:${team}")`];
  return [
    ...readers,
    ...writers.map((r) => `update("team:${team}/${r}")`),
    ...(table === 'projects' ? [`delete("team:${team}/bauherr")`] : []),
  ];
}

export function validRowId(id) {
  return typeof id === 'string' && ROW_ID.test(id);
}

function parseStamps(raw) {
  if (typeof raw !== 'string') return {};
  try {
    const parsed = JSON.parse(raw);
    if (!parsed || typeof parsed !== 'object' || Array.isArray(parsed)) return {};
    const out = {};
    for (const [k, s] of Object.entries(parsed)) {
      if (s && Number.isFinite(s.at) && typeof s.by === 'string') out[k] = { at: s.at, by: s.by };
    }
    return out;
  } catch {
    return {};
  }
}

const ZERO = { at: 0, by: '' };

function compareStamps(a, b) {
  if (a.at !== b.at) return a.at < b.at ? -1 : 1;
  return a.by < b.by ? -1 : a.by > b.by ? 1 : 0;
}

/** Canonical JSON: sorted object keys, no whitespace; `undefined`/`null` (absent) is the empty string. */
export function canonical(value) {
  if (value === undefined || value === null) return '';
  if (Array.isArray(value)) return `[${value.map(canonical).join(',')}]`;
  if (typeof value === 'object') {
    return `{${Object.keys(value).sort().map((k) => `${JSON.stringify(k)}:${canonical(value[k])}`).join(',')}}`;
  }
  return JSON.stringify(value);
}

/** Only the stored columns: Appwrite's `$` attributes are dropped. */
function columnsOf(row) {
  return Object.fromEntries(Object.entries(row ?? {}).filter(([k]) => !k.startsWith('$')));
}

/** Merges two stored rows of the same id. `null` stands for a missing row. Commutative and idempotent. */
export function mergeRows(a, b) {
  if (!a) return mergeRows(b, b);
  if (!b) return mergeRows(a, a);
  const x = columnsOf(a);
  const y = columnsOf(b);
  const xs = parseStamps(x.stamps);
  const ys = parseStamps(y.stamps);
  const keys = new Set([...Object.keys(x), ...Object.keys(y), ...Object.keys(xs), ...Object.keys(ys), 'deleted']);
  const out = {};
  const stamps = {};
  for (const key of [...keys].sort()) {
    if (COMMON.has(key) && key !== 'deleted') continue;
    const sx = xs[key] ?? ZERO;
    const sy = ys[key] ?? ZERO;
    const vx = key === 'deleted' ? x.deleted === true : x[key];
    const vy = key === 'deleted' ? y.deleted === true : y[key];
    const byStamp = compareStamps(sx, sy);
    const takeX = byStamp !== 0 ? byStamp > 0 : canonical(vx) >= canonical(vy);
    const [stamp, value] = takeX ? [sx, vx] : [sy, vy];
    if (stamp.at !== 0 || stamp.by !== '') stamps[key] = stamp;
    out[key] = value === undefined ? null : value;
  }
  const projectIds = [x.projectId, y.projectId].filter((p) => typeof p === 'string' && p !== '').sort();
  const sortKeys = [x.sortKey, y.sortKey].filter((s) => Number.isInteger(s) && s !== 0);
  out.projectId = projectIds[0] ?? '';
  out.sortKey = sortKeys.length ? Math.min(...sortKeys) : 0;
  out.stamps = JSON.stringify(Object.fromEntries(Object.keys(stamps).sort().map((k) => [k, stamps[k]])));
  out.deleted = out.deleted === true;
  return out;
}

/**
 * One merge request. `sdk`: `rolesIn(userId, teamId)` -> the roles of the caller's confirmed membership (null for none),
 * `getRow(table, rowId)` -> row or null, `upsertRow(table, rowId, data, permissions)`. Returns `{ status, body }`; the
 * body of a success is the merged row. S1: the project's row must exist and the caller must be a member of its project
 * team with a writing role.
 */
export async function runMerge(sdk, userId, request) {
  const { table, rowId, row } = request ?? {};
  if (!(table in TABLES) || !validRowId(rowId) || !row || typeof row !== 'object' || Array.isArray(row)) {
    return { status: 400, body: { ok: false, error: 'bad request' } };
  }
  if (!userId) return { status: 403, body: { ok: false, error: 'forbidden' } };
  const current = await sdk.getRow(table, rowId);
  const projectId = current?.projectId || row.projectId;
  if (!validProjectId(projectId) || (table === 'projects' && rowId !== projectId)) {
    return { status: 400, body: { ok: false, error: 'bad request' } };
  }
  // The stored row's project decides, so a row of a foreign project answers 403 and reveals nothing.
  if (!mayWrite(table, (await sdk.rolesIn(userId, teamOf(projectId))) ?? [])) return { status: 403, body: { ok: false, error: 'forbidden' } };
  // A row never moves to another project.
  if (current && row.projectId && current.projectId !== row.projectId) {
    return { status: 409, body: { ok: false, error: 'project mismatch' } };
  }
  // Projects are created by the `projects` function only (bauherr); without its row nothing of the project is written.
  const project = table === 'projects' ? current : await sdk.getRow('projects', projectId);
  if (!project) return { status: 403, body: { ok: false, error: 'no project' } };
  const merged = mergeRows(current, row);
  await sdk.upsertRow(table, rowId, merged, rowPermissions(table, projectId));
  return { status: 200, body: { ok: true, row: merged } };
}
