// Server-side field merge (R8): the same rule as the apps' FieldMerge (Android D8): per field the greater stamp
// (at, then by) wins; on an equal stamp the greater canonical JSON wins, an absent value sorts first. `deleted` is a
// field like any other. Rows travel in their stored form: `{ projectId, sortKey, stamps: "<json>", deleted, ...columns }`.

const COMMON = new Set(['projectId', 'sortKey', 'stamps', 'deleted']);
const ROW_ID = /^[A-Za-z0-9][A-Za-z0-9._-]{0,35}$/;

/** Every synced table; `lead` tables are written by bauherr and architekt only (the table permissions). */
export const TABLES = {
  projects: 'lead', trades: 'lead', offers: 'lead', notifications: 'lead', firms: 'lead',
  members: 'all', documents: 'all', inspections: 'all', steps: 'all', defects: 'all',
  signatures: 'all', photos: 'all', protocols: 'all', outgoing: 'all',
};
const LEADS = ['bauherr', 'architekt'];
const ALL = ['bauherr', 'architekt', 'handwerker'];

/** Whether a member of `teams` may write `table` (mirrors the table permissions of appwrite.config.json). */
export function mayWrite(table, teams) {
  const who = TABLES[table] === 'lead' ? LEADS : TABLES[table] === 'all' ? ALL : [];
  return teams.some((t) => who.includes(t));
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
 * One merge request. `sdk`: `teamsOf(userId)` -> team ids, `getRow(table, rowId)` -> row or null,
 * `upsertRow(table, rowId, data)`. Returns `{ status, body }`; the body of a success is the merged row.
 */
export async function runMerge(sdk, userId, request) {
  const { table, rowId, row } = request ?? {};
  if (!(table in TABLES) || !validRowId(rowId) || !row || typeof row !== 'object' || Array.isArray(row)) {
    return { status: 400, body: { ok: false, error: 'bad request' } };
  }
  if (!userId || !mayWrite(table, await sdk.teamsOf(userId))) return { status: 403, body: { ok: false, error: 'forbidden' } };
  const current = await sdk.getRow(table, rowId);
  // A row never moves to another project.
  if (current && current.projectId && row.projectId && current.projectId !== row.projectId) {
    return { status: 409, body: { ok: false, error: 'project mismatch' } };
  }
  const merged = mergeRows(current, row);
  await sdk.upsertRow(table, rowId, merged);
  return { status: 200, body: { ok: true, row: merged } };
}
