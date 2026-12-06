import { AppwriteException, Client, Query, TablesDB, Users } from 'node-appwrite';
import { runMerge } from './merge.js';

const DATABASE_ID = 'baupilot';

// Executed by an app (POST, body `{ table, rowId, row }`); the caller is `x-appwrite-user-id`.
export default async ({ req, res, error }) => {
  const client = new Client()
    .setEndpoint(process.env.APPWRITE_FUNCTION_API_ENDPOINT)
    .setProject(process.env.APPWRITE_FUNCTION_PROJECT_ID)
    .setKey(req.headers['x-appwrite-key']);
  const tables = new TablesDB(client);
  const users = new Users(client);

  const sdk = {
    async rolesIn(userId, teamId) {
      const { memberships } = await users.listMemberships({ userId, queries: [Query.equal('teamId', teamId)] });
      const confirmed = memberships.filter((m) => m.confirm && m.teamId === teamId);
      return confirmed.length ? confirmed.flatMap((m) => m.roles) : null;
    },
    async getRow(table, rowId) {
      try {
        return await tables.getRow({ databaseId: DATABASE_ID, tableId: table, rowId });
      } catch (e) {
        if (e instanceof AppwriteException && e.code === 404) return null;
        throw e;
      }
    },
    async upsertRow(table, rowId, data, permissions) {
      await tables.upsertRow({ databaseId: DATABASE_ID, tableId: table, rowId, data, permissions });
    },
  };

  try {
    const { status, body } = await runMerge(sdk, req.headers['x-appwrite-user-id'], req.bodyJson);
    return res.json(body, status);
  } catch (e) {
    error(`merge failed: ${e?.message ?? e}`);
    return res.json({ ok: false, error: 'merge failed' }, 500);
  }
};
