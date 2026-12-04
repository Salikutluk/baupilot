import { createHash } from 'node:crypto';

// firm-mail (M9 W5/W7): an `outgoing` row written by an app becomes one e-mail to the firm through Appwrite Messaging.
// Firms are no Appwrite users, so each gets a mail-only user `firm-<hash>` with the firm's address as its target.

export const KINDS = ['defect-reminder', 'offer-reminder', 'award'];

/** Deterministic message id per outgoing row: a second run of the same row hits 409 and sends nothing. */
export function messageIdFor(rowId) {
  return `m${createHash('sha256').update(rowId).digest('hex').slice(0, 35)}`;
}

/** Deterministic user id of a firm's mail user (36 chars max). */
export function firmUserId(firmId) {
  return `firm-${createHash('sha256').update(firmId).digest('hex').slice(0, 31)}`;
}

const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

/** Plain-text mail for `kind`; `ref` is the defect or offer row, `project` the project row. */
export function composeMail(kind, firm, ref, project) {
  const address = project?.address ? ` (${project.address})` : '';
  const hello = `Guten Tag ${firm.name},`;
  const bye = 'Mit freundlichen Grüßen\nIhr Bauherr über Baupilot';
  switch (kind) {
    case 'defect-reminder':
      return {
        subject: `Erinnerung: Mangel „${ref.title}“`,
        content: `${hello}\n\nwir erinnern an den offenen Mangel „${ref.title}“ am Bauvorhaben${address}. ` +
          `${ref.deadlineLabel ? `${ref.deadlineLabel}. ` : ''}Bitte melden Sie sich zur Behebung.\n\n${bye}`,
      };
    case 'offer-reminder':
      return {
        subject: 'Erinnerung: Angebot',
        content: `${hello}\n\nwir warten noch auf Ihr Angebot für das Bauvorhaben${address}. ` +
          `Bitte senden Sie es uns zu.\n\n${bye}`,
      };
    case 'award':
      return {
        subject: 'Auftragserteilung',
        content: `${hello}\n\nwir beauftragen Sie auf Grundlage Ihres Angebots${ref.price ? ` über ${ref.price}` : ''} ` +
          `für das Bauvorhaben${address}. Die schriftliche Bestätigung folgt.\n\n${bye}`,
      };
    default:
      return null;
  }
}

/**
 * Sends the mail of one `outgoing` row; idempotent per row id. `sdk`: `getRow(table, id)` -> row or null,
 * `ensureMailUser(userId, email, name)`, `createEmail({ messageId, subject, content, users })` (throws `code: 409`
 * for a known id), `markRow(rowId, data)`. Returns `{ outcome }`: sent, duplicate, skipped:<reason>.
 */
export async function runFirmMail(sdk, row, now = new Date()) {
  if (!row || row.deleted === true) return { outcome: 'skipped:deleted' };
  if (row.sentAt) return { outcome: 'skipped:sent' };
  if (!KINDS.includes(row.kind)) return { outcome: 'skipped:kind' };
  const firm = row.firmId ? await sdk.getRow('firms', row.firmId) : null;
  if (!firm || firm.deleted === true) return mark(sdk, row, 'no-firm');
  if (!EMAIL.test(firm.email ?? '')) return mark(sdk, row, 'no-email');
  const ref = await sdk.getRow(row.kind === 'defect-reminder' ? 'defects' : 'offers', row.refId);
  if (!ref) return mark(sdk, row, 'no-ref');
  const project = row.projectId ? await sdk.getRow('projects', row.projectId) : null;
  const mail = composeMail(row.kind, firm, ref, project);
  const userId = firmUserId(firm.$id);
  await sdk.ensureMailUser(userId, firm.email, firm.name);
  let outcome = 'sent';
  try {
    await sdk.createEmail({ messageId: messageIdFor(row.$id), subject: mail.subject, content: mail.content, users: [userId] });
  } catch (e) {
    if (e?.code !== 409) throw e;
    outcome = 'duplicate';
  }
  await sdk.markRow(row.$id, { sentAt: now.toISOString(), error: null });
  return { outcome };
}

async function mark(sdk, row, error) {
  if (row.error !== error) await sdk.markRow(row.$id, { error });
  return { outcome: `skipped:${error}` };
}
