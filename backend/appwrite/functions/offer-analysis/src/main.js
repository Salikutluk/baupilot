import Anthropic from '@anthropic-ai/sdk';
import { AppwriteException, Client, Query, Storage, TablesDB } from 'node-appwrite';
import { runOfferAnalysis } from './analysis.js';

const DATABASE_ID = 'baupilot';
const BUCKET = 'pdfs';
const MODEL = 'claude-opus-5-5';

// Triggered by `offers` and `documents` row events; the event payload is the row. Without ANTHROPIC_API_KEY it does nothing.
export default async ({ req, res, log, error }) => {
  if (!process.env.ANTHROPIC_API_KEY) {
    log('ANTHROPIC_API_KEY not set');
    return res.json({ outcome: 'disabled' });
  }
  const client = new Client()
    .setEndpoint(process.env.APPWRITE_FUNCTION_API_ENDPOINT)
    .setProject(process.env.APPWRITE_FUNCTION_PROJECT_ID)
    .setKey(req.headers['x-appwrite-key']);
  const tables = new TablesDB(client);
  const storage = new Storage(client);
  const claude = new Anthropic();

  const sdk = {
    async getRow(table, rowId) {
      try {
        return await tables.getRow({ databaseId: DATABASE_ID, tableId: table, rowId });
      } catch (e) {
        if (e instanceof AppwriteException && e.code === 404) return null;
        throw e;
      }
    },
    async listRows(table, projectId, filters) {
      const queries = [Query.equal('projectId', projectId), Query.limit(100),
        ...Object.entries(filters).map(([k, v]) => Query.equal(k, v))];
      return (await tables.listRows({ databaseId: DATABASE_ID, tableId: table, queries })).rows;
    },
    async updateRow(table, rowId, data) {
      await tables.updateRow({ databaseId: DATABASE_ID, tableId: table, rowId, data });
    },
    async download(fileId) {
      try {
        return Buffer.from(await storage.getFileDownload({ bucketId: BUCKET, fileId }));
      } catch (e) {
        if (e instanceof AppwriteException && e.code === 404) return null;
        throw e;
      }
    },
  };

  /** One structured answer; the PDF (if any) goes first. */
  const ask = async (prompt, schema, pdf) => {
    const content = [{ type: 'text', text: prompt }];
    if (pdf) content.unshift({ type: 'document', source: { type: 'base64', media_type: 'application/pdf', data: pdf.toString('base64') } });
    const response = await claude.beta.messages.create({
      model: MODEL,
      max_tokens: 16000,
      betas: ['server-side-fallback-2026-07-01'],
      fallbacks: 'default',
      output_config: { effort: 'medium', format: { type: 'json_schema', schema } },
      messages: [{ role: 'user', content }],
    });
    if (response.stop_reason !== 'end_turn') throw new Error(`stop_reason ${response.stop_reason}`);
    const text = response.content.filter((b) => b.type === 'text').map((b) => b.text).join('');
    return JSON.parse(text);
  };

  const event = req.headers['x-appwrite-event'] ?? '';
  const row = req.bodyJson;
  // The row names its table; the event header is the fallback.
  const table = row?.$tableId ?? row?.$collectionId ?? event.split('.')[3];
  try {
    const result = await runOfferAnalysis({ sdk, ask }, table, row);
    log(JSON.stringify({ event, table, row: row?.$id, ...result }));
    return res.json(result);
  } catch (e) {
    error(`offer-analysis failed: ${e?.message ?? e}`);
    return res.json({ outcome: 'failed' }, 500);
  }
};
