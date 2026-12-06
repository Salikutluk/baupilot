import { AppwriteException, Client, Query, TablesDB, Teams, Users } from 'node-appwrite';
import { runProjects } from './projects.js';

const DATABASE_ID = 'baupilot';

export default async ({ req, res, error }) => {
  const client = new Client()
    .setEndpoint(process.env.APPWRITE_FUNCTION_API_ENDPOINT)
    .setProject(process.env.APPWRITE_FUNCTION_PROJECT_ID)
    .setKey(req.headers['x-appwrite-key']);
  const tables = new TablesDB(client);
  const teams = new Teams(client);
  const users = new Users(client);

  const sdk = {
    async rolesIn(userId, teamId) {
      const { memberships } = await users.listMemberships({ userId, queries: [Query.equal('teamId', teamId)] });
      const confirmed = memberships.filter((m) => m.confirm && m.teamId === teamId);
      return confirmed.length ? confirmed.flatMap((m) => m.roles) : null;
    },
    async createTeam(teamId, name) {
      await teams.create({ teamId, name });
    },
    // With an API key Appwrite adds the user directly (no invitation mail).
    async addMember(teamId, userId, roles) {
      await teams.createMembership({ teamId, roles, userId });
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
    const { status, body } = await runProjects(sdk, req.headers['x-appwrite-user-id'], req.bodyJson);
    return res.json(body, status);
  } catch (e) {
    error(`projects failed: ${e?.message ?? e}`);
    return res.json({ ok: false, error: 'failed' }, 500);
  }
};
