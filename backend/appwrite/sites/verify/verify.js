// E-mail verification page: Appwrite's verification mail (`POST /account/verification`, sent by the apps right after
// „Konto erstellen“) links here with `?userId=…&secret=…`; the page confirms the address with `PUT /account/verification`
// (Account.updateVerification, scope public: no session needed). Plain module, no build step, testable in Node.

export const ENDPOINT = 'https://api.mybaupilot.app/v1';
// The Appwrite project id, the same as `projectId` in appwrite.config.json (created by the deploy pipeline).
export const PROJECT_ID = 'baupilot';

/** The verification parameters of the link, or null when one is missing. */
export function parseVerification(search) {
  const params = new URLSearchParams(search);
  const userId = params.get('userId');
  const secret = params.get('secret');
  return userId && secret ? { userId, secret } : null;
}

/** Calls Appwrite; resolves to a German result text. */
export async function submitVerification(fetchImpl, { userId, secret }) {
  let response;
  try {
    response = await fetchImpl(`${ENDPOINT}/account/verification`, {
      method: 'PUT',
      headers: { 'Content-Type': 'application/json', 'X-Appwrite-Project': PROJECT_ID },
      body: JSON.stringify({ userId, secret }),
    });
  } catch {
    return { ok: false, text: 'Keine Verbindung. Bitte laden Sie die Seite später erneut.' };
  }
  if (response.ok) return { ok: true, text: 'Ihre E-Mail-Adresse ist bestätigt. Sie können die App wie gewohnt weiter nutzen.' };
  if (response.status === 401 || response.status === 404) {
    return { ok: false, text: 'Der Link ist abgelaufen oder wurde schon benutzt. Ist Ihre Adresse schon bestätigt, müssen Sie nichts weiter tun.' };
  }
  if (response.status === 429) return { ok: false, text: 'Zu viele Versuche. Bitte versuchen Sie es in einer Stunde erneut.' };
  return { ok: false, text: 'Die E-Mail-Adresse konnte nicht bestätigt werden. Bitte versuchen Sie es später erneut.' };
}

/** Browser wiring: confirms at once when the page opens; does nothing under Node. */
export async function mount(doc, location, fetchImpl) {
  const message = doc.getElementById('message');
  const verification = parseVerification(location.search);
  if (!verification) {
    message.textContent = 'Der Link ist unvollständig. Bitte öffnen Sie ihn direkt aus der E-Mail.';
    return;
  }
  message.textContent = 'Ihre E-Mail-Adresse wird bestätigt …';
  const result = await submitVerification(fetchImpl, verification);
  message.textContent = result.text;
}

if (typeof document !== 'undefined') mount(document, window.location, window.fetch.bind(window));
