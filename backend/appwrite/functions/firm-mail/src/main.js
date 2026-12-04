import { AppwriteException, Client, Messaging, TablesDB, Users } from 'node-appwrite';
import { runFirmMail } from './mail.js';

const DATABASE_ID = 'baupilot';

// Triggered by `databases.baupilot.tables.outgoing.rows.*.create|update`; the event payload is the row.
export default async ({ req, res, log, error }) => {
  const client = new Client()
    .setEndpoint(process.env.APPWRITE_FUNCTION_API_ENDPOINT)
    .setProject(process.env.APPWRITE_FUNCTION_PROJECT_ID)
    .setKey(req.headers['x-appwrite-key']);
  const tables = new TablesDB(client);
  const users = new Users(client);
  const messaging = new Messaging(client);
  const notFound = (e) => e instanceof AppwriteException && e.code === 404;

  const sdk = {
    async getRow(table, rowId) {
      try {
        return await tables.getRow({ databaseId: DATABASE_ID, tableId: table, rowId });
      } catch (e) {
        if (notFound(e)) return null;
        throw e;
      }
    },
    async ensureMailUser(userId, email, name) {
      try {
        const user = await users.get({ userId });
        if (user.email !== email) await users.updateEmail({ userId, email });
      } catch (e) {
        if (!notFound(e)) throw e;
        await users.create({ userId, email, name });
      }
    },
    async createEmail({ messageId, subject, content, users: to }) {
      await messaging.createEmail({ messageId, subject, content, users: to });
    },
    async markRow(rowId, data) {
      await tables.updateRow({ databaseId: DATABASE_ID, tableId: 'outgoing', rowId, data });
    },
  };

  try {
    const result = await runFirmMail(sdk, req.bodyJson);
    log(JSON.stringify(result));
    return res.json(result);
  } catch (e) {
    error(`firm-mail failed: ${e?.message ?? e}`);
    return res.json({ outcome: 'failed' }, 500);
  }
};
