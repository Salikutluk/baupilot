import { Client, Query, Storage, TablesDB, Teams, Users } from 'node-appwrite';
import { runAccount } from './account.js';

const DATABASE_ID = 'baupilot';

export default async ({ req, res, error }) => {
  const client = new Client()
    .setEndpoint(process.env.APPWRITE_FUNCTION_API_ENDPOINT)
    .setProject(process.env.APPWRITE_FUNCTION_PROJECT_ID)
    .setKey(req.headers['x-appwrite-key']);
  const tables = new TablesDB(client);
  const teams = new Teams(client);
  const users = new Users(client);
  const storage = new Storage(client);

  const sdk = {
    async membershipsOf(userId) {
      return (await users.listMemberships({ userId, queries: [Query.limit(100)] })).memberships
        .map((m) => ({ teamId: m.teamId, membershipId: m.$id, roles: m.roles, confirm: m.confirm }));
    },
    async teamMembers(teamId) {
      return (await teams.listMemberships({ teamId, queries: [Query.limit(100)] })).memberships
        .map((m) => ({ userId: m.userId, roles: m.roles, confirm: m.confirm }));
    },
    deleteRow: (table, rowId) => tables.deleteRow({ databaseId: DATABASE_ID, tableId: table, rowId }),
    deleteMembership: (teamId, membershipId) => teams.deleteMembership({ teamId, membershipId }),
    deleteFile: (bucket, fileId) => storage.deleteFile({ bucketId: bucket, fileId }),
    deleteUser: (userId) => users.delete({ userId }),
  };

  try {
    const { status, body } = await runAccount(sdk, req.headers['x-appwrite-user-id'], req.bodyJson);
    return res.json(body, status);
  } catch (e) {
    error(`account failed: ${e?.message ?? e}`);
    return res.json({ ok: false, error: 'failed' }, 500);
  }
};
