import { Client, Messaging } from 'node-appwrite';
import { runWelcome } from './welcome.js';

// Triggered by `users.*.create`; the event payload is the new user.
export default async ({ req, res, log, error }) => {
  const client = new Client()
    .setEndpoint(process.env.APPWRITE_FUNCTION_API_ENDPOINT)
    .setProject(process.env.APPWRITE_FUNCTION_PROJECT_ID)
    .setKey(req.headers['x-appwrite-key']);
  const messaging = new Messaging(client);

  const sdk = {
    async createEmail({ messageId, subject, content, users }) {
      await messaging.createEmail({ messageId, subject, content, users });
    },
  };

  try {
    const result = await runWelcome(sdk, req.bodyJson);
    log(JSON.stringify(result));
    return res.json(result);
  } catch (e) {
    error(`welcome-mail failed: ${e?.message ?? e}`);
    return res.json({ outcome: 'failed' }, 500);
  }
};
