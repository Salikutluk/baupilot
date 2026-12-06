// Usage (from backend/appwrite/deploy/migrate-s1, after `npm install`):
//   APPWRITE_API_KEY=… [APPWRITE_ENDPOINT=https://api.mybaupilot.app/v1] [DRY_RUN=1] node main.js
// The key needs the scopes rows.read, rows.write, teams.read, teams.write, files.read, files.write.
import { AppwriteException, Client, Query, Storage, TablesDB, Teams } from 'node-appwrite';
import { readFileSync } from 'node:fs';
import { migrate } from './migrate.js';

const config = JSON.parse(readFileSync(new URL('../../appwrite.config.json', import.meta.url), 'utf8'));
const DATABASE_ID = config.tablesDB[0].$id;
const key = process.env.APPWRITE_API_KEY;
if (!key) {
  console.error('APPWRITE_API_KEY is not set');
  process.exit(1);
}
const client = new Client()
  .setEndpoint(process.env.APPWRITE_ENDPOINT ?? config.endpoint)
  .setProject(config.projectId)
  .setKey(key);
const tables = new TablesDB(client);
const storage = new Storage(client);
const teams = new Teams(client);

const page = ({ limit, after }) => [Query.limit(limit), ...(after ? [Query.cursorAfter(after)] : [])];
const created = async (call) => {
  try {
    await call();
    return true;
  } catch (e) {
    if (e instanceof AppwriteException && e.code === 409) return false;
    throw e;
  }
};

const sdk = {
  async listRows(table, { projectId, ...rest }) {
    const queries = [...(projectId ? [Query.equal('projectId', projectId)] : []), ...page(rest)];
    return (await tables.listRows({ databaseId: DATABASE_ID, tableId: table, queries })).rows;
  },
  async updateRowPermissions(table, rowId, permissions) {
    await tables.updateRow({ databaseId: DATABASE_ID, tableId: table, rowId, permissions });
  },
  createTeam: (teamId, name) => created(() => teams.create({ teamId, name: String(name).slice(0, 128) })),
  addMember: (teamId, userId, roles) => created(() => teams.createMembership({ teamId, roles, userId })),
  async listFiles(bucket, { namePrefix, ...rest }) {
    return (await storage.listFiles({ bucketId: bucket, queries: [Query.startsWith('name', namePrefix), ...page(rest)] })).files;
  },
  async updateFilePermissions(bucket, fileId, permissions) {
    await storage.updateFile({ bucketId: bucket, fileId, permissions });
  },
};

const dryRun = process.env.DRY_RUN === '1';
const result = await migrate(sdk, { dryRun, log: (line) => console.log(line) });
console.log(`${dryRun ? '[dry-run] ' : ''}${JSON.stringify(result)}`);
