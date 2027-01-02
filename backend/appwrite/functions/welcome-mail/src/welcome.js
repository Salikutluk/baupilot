import { createHash } from 'node:crypto';

// welcome-mail: a new account (`users.*.create`) gets one welcome e-mail through Appwrite Messaging, the same way
// firm-mail writes to firms. The confirmation link comes in Appwrite's own verification mail, which the apps request
// right after „Konto erstellen“; this mail only greets and points to it.

/** Deterministic message id per user: a second run for the same user hits 409 and sends nothing. */
export function messageIdFor(userId) {
  return `w${createHash('sha256').update(userId).digest('hex').slice(0, 35)}`;
}

const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

/**
 * Why [user] gets no welcome mail, or null when it does. firm-mail's mail-only users (`firm-…`) are firms, not
 * customers; an invited user (created by a team invitation, no password yet) got the invitation mail instead.
 */
export function skipReason(user) {
  if (!user || typeof user.$id !== 'string') return 'no-user';
  if (user.$id.startsWith('firm-')) return 'firm';
  if (!EMAIL.test(user.email ?? '')) return 'no-email';
  if (!user.passwordUpdate) return 'invited';
  return null;
}

/** The first word of the account name, for the greeting; empty when there is no name. */
function firstName(name) {
  return (name ?? '').trim().split(/\s+/)[0] ?? '';
}

/** Plain-text welcome mail. */
export function composeWelcome(user) {
  const name = firstName(user.name);
  return {
    subject: 'Willkommen bei Baupilot',
    content: `${name ? `Hallo ${name},` : 'Hallo,'}\n\n` +
      'willkommen bei Baupilot! Ihr Konto ist angelegt und Sie können direkt loslegen: Bauvorhaben anlegen, ' +
      'Gewerke planen, Angebote vergleichen und Abnahmen mit Fotos und Protokoll festhalten.\n\n' +
      'Bitte bestätigen Sie noch Ihre E-Mail-Adresse. Den Link dazu haben wir Ihnen in einer eigenen E-Mail geschickt. ' +
      'Nur mit einer bestätigten Adresse können wir Ihnen zum Beispiel ein neues Passwort zusenden.\n\n' +
      'Haben Sie dieses Konto nicht angelegt, können Sie diese E-Mail einfach ignorieren.\n\n' +
      'Viel Erfolg mit Ihrem Bauvorhaben!\nIhr Baupilot-Team',
  };
}

/**
 * Sends the welcome mail of one new user; idempotent per user id. `sdk`: `createEmail({ messageId, subject, content,
 * users })` (throws `code: 409` for a known id). Returns `{ outcome }`: sent, duplicate, skipped:<reason>.
 */
export async function runWelcome(sdk, user) {
  const reason = skipReason(user);
  if (reason) return { outcome: `skipped:${reason}` };
  const mail = composeWelcome(user);
  try {
    await sdk.createEmail({ messageId: messageIdFor(user.$id), subject: mail.subject, content: mail.content, users: [user.$id] });
  } catch (e) {
    if (e?.code !== 409) throw e;
    return { outcome: 'duplicate' };
  }
  return { outcome: 'sent' };
}
