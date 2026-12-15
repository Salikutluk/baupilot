import { test } from 'node:test';
import assert from 'node:assert/strict';
import { runOfferAnalysis, STAMP_BY } from '../functions/offer-analysis/src/analysis.js';

const AT = 1_765_000_000_000;
const pdf = Buffer.from('%PDF-1.4');

function world() {
  const rows = {
    'trades/p1.screed': { $id: 'p1.screed', projectId: 'p1', id: 'screed', name: 'Estrich', stamps: '{"name":{"at":1,"by":"u"}}' },
    'documents/dc_a': { $id: 'dc_a', projectId: 'p1', fileId: 'f_a', fileSha256: 'sha-a' },
    'documents/dc_b': { $id: 'dc_b', projectId: 'p1', fileId: 'f_b', fileSha256: 'sha-b' },
    'offers/of_a': { $id: 'of_a', projectId: 'p1', tradeId: 'screed', firm: 'Wagner', price: '9.800 €', documentId: 'dc_a', stamps: '{}' },
    'offers/of_b': { $id: 'of_b', projectId: 'p1', tradeId: 'screed', firm: 'Hahn', price: '10.450 €', documentId: 'dc_b', stamps: '{}' },
  };
  const asked = [];
  const files = { f_a: pdf, f_b: pdf };
  const sdk = {
    async getRow(t, id) { return rows[`${t}/${id}`] ?? null; },
    async listRows(t, projectId, filters) {
      return Object.entries(rows).filter(([k, r]) => k.startsWith(`${t}/`) && r.projectId === projectId
        && Object.entries(filters).every(([f, v]) => r[f] === v)).map(([, r]) => r);
    },
    async updateRow(t, id, data) { Object.assign(rows[`${t}/${id}`], data); },
    async download(id) { return files[id] ?? null; },
  };
  const ask = async (prompt, schema, file) => {
    asked.push({ prompt, file: !!file });
    if (file) return { total: '9.800 €', summary: 'Zementestrich', facts: [{ label: 'Dicke', value: '65 mm' }], excluded: [] };
    return { rows: [{ label: 'Dicke', values: ['65 mm', '50 mm'] }, { label: 'kaputt', values: ['x'] }], differences: ['Hahn heizt auf.'], watch: [] };
  };
  return { rows, files, asked, deps: { sdk, ask } };
}

test('an offer is read once per file and stored with its stamp', async () => {
  const w = world();
  assert.deepEqual(await runOfferAnalysis(w.deps, 'offers', w.rows['offers/of_a'], AT), { outcome: 'done', analysed: 1, compared: 0 });
  const stored = JSON.parse(w.rows['offers/of_a'].analysis);
  assert.equal(stored.summary, 'Zementestrich');
  assert.equal(stored.fileSha256, 'sha-a');
  assert.deepEqual(JSON.parse(w.rows['offers/of_a'].stamps).analysis, { at: AT, by: STAMP_BY });
  assert.ok(w.asked[0].prompt.includes('„Estrich“'));
  // Its own update fires the event again: nothing is asked twice.
  assert.deepEqual(await runOfferAnalysis(w.deps, 'offers', w.rows['offers/of_a'], AT + 1), { outcome: 'done', analysed: 0, compared: 0, skipped: ['of_a: already read'] });
  assert.equal(w.asked.length, 1);
});

test('the second analysed offer compares the trade, once per set of offers', async () => {
  const w = world();
  await runOfferAnalysis(w.deps, 'offers', w.rows['offers/of_a'], AT);
  assert.deepEqual(await runOfferAnalysis(w.deps, 'offers', w.rows['offers/of_b'], AT), { outcome: 'done', analysed: 1, compared: 1 });
  const comparison = JSON.parse(w.rows['trades/p1.screed'].offerComparison);
  assert.deepEqual(comparison.offerIds, ['of_a', 'of_b']);
  assert.deepEqual(comparison.rows, [{ label: 'Dicke', values: ['65 mm', '50 mm'] }]);
  assert.deepEqual(comparison.differences, ['Hahn heizt auf.']);
  const stamps = JSON.parse(w.rows['trades/p1.screed'].stamps);
  assert.deepEqual(stamps.name, { at: 1, by: 'u' });
  assert.deepEqual(stamps.offerComparison, { at: AT, by: STAMP_BY });
  assert.equal(w.asked.length, 3);
  assert.deepEqual(await runOfferAnalysis(w.deps, 'offers', w.rows['offers/of_b'], AT + 5), { outcome: 'done', analysed: 0, compared: 0, skipped: ['of_b: already read'] });
  // A new price is a new basis.
  w.rows['offers/of_b'].price = '10.000 €';
  assert.equal((await runOfferAnalysis(w.deps, 'offers', w.rows['offers/of_b'], AT + 6)).compared, 1);
});

test('a missing file waits for the document update; a failed read is stored and not retried', async () => {
  const w = world();
  delete w.files.f_a;
  assert.equal((await runOfferAnalysis(w.deps, 'offers', w.rows['offers/of_a'], AT)).analysed, 0);
  w.files.f_a = pdf;
  assert.equal((await runOfferAnalysis(w.deps, 'documents', w.rows['documents/dc_a'], AT)).analysed, 1);

  const v = world();
  v.deps.ask = async () => { throw new Error('stop_reason refusal'); };
  await runOfferAnalysis(v.deps, 'offers', v.rows['offers/of_a'], AT);
  assert.equal(JSON.parse(v.rows['offers/of_a'].analysis).error, 'stop_reason refusal');
  assert.equal((await runOfferAnalysis(v.deps, 'offers', v.rows['offers/of_a'], AT)).analysed, 0);
});

test('offers without document or trade and other tables are skipped', async () => {
  const w = world();
  w.rows['offers/of_a'].tradeId = '';
  assert.equal((await runOfferAnalysis(w.deps, 'offers', w.rows['offers/of_a'], AT)).analysed, 0);
  assert.deepEqual(await runOfferAnalysis(w.deps, 'offers', { ...w.rows['offers/of_b'], deleted: true }, AT), { outcome: 'skipped' });
  assert.equal((await runOfferAnalysis(w.deps, 'trades', w.rows['trades/p1.screed'], AT)).analysed, 0);
  assert.equal(w.asked.length, 0);
});
