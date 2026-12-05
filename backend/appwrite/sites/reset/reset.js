// Password reset page (M9 W18): Appwrite's recovery mail links here with `?userId=…&secret=…`; the form sets the new
// password with `PUT /account/recovery` (Account.updateRecovery). Plain module, no build step, testable in Node.

export const ENDPOINT = 'https://api.mybaupilot.app/v1';
// The Appwrite project id, the same as `projectId` in appwrite.config.json (created by the deploy pipeline).
export const PROJECT_ID = 'baupilot';
export const MIN_LENGTH = 8;

/** The recovery parameters of the link, or null when one is missing. */
export function parseRecovery(search) {
  const params = new URLSearchParams(search);
  const userId = params.get('userId');
  const secret = params.get('secret');
  return userId && secret ? { userId, secret } : null;
}

/** The German error for the two fields, or null when they can be sent. */
export function validate(password, repeat) {
  if (password.length < MIN_LENGTH) return `Das Passwort braucht mindestens ${MIN_LENGTH} Zeichen.`;
  if (password !== repeat) return 'Die Passwörter stimmen nicht überein.';
  return null;
}

/** Calls Appwrite; resolves to a German result text. */
export async function submitRecovery(fetchImpl, { userId, secret }, password) {
  let response;
  try {
    response = await fetchImpl(`${ENDPOINT}/account/recovery`, {
      method: 'PUT',
      headers: { 'Content-Type': 'application/json', 'X-Appwrite-Project': PROJECT_ID },
      body: JSON.stringify({ userId, secret, password }),
    });
  } catch {
    return { ok: false, text: 'Keine Verbindung. Bitte später erneut versuchen.' };
  }
  if (response.ok) return { ok: true, text: 'Ihr Passwort ist geändert. Sie können sich jetzt in der App anmelden.' };
  if (response.status === 401 || response.status === 404) {
    return { ok: false, text: 'Der Link ist abgelaufen oder wurde schon benutzt. Bitte fordern Sie in der App einen neuen an.' };
  }
  return { ok: false, text: 'Das Passwort konnte nicht geändert werden.' };
}

/** Browser wiring; does nothing under Node. */
export function mount(doc, location, fetchImpl) {
  const form = doc.getElementById('reset');
  const message = doc.getElementById('message');
  const recovery = parseRecovery(location.search);
  if (!recovery) {
    form.hidden = true;
    message.textContent = 'Der Link ist unvollständig. Bitte öffnen Sie ihn direkt aus der E-Mail.';
    return;
  }
  form.addEventListener('submit', async (event) => {
    event.preventDefault();
    const error = validate(form.password.value, form.repeat.value);
    if (error) {
      message.textContent = error;
      return;
    }
    form.submit.disabled = true;
    const result = await submitRecovery(fetchImpl, recovery, form.password.value);
    message.textContent = result.text;
    if (result.ok) form.hidden = true;
    else form.submit.disabled = false;
  });
}

if (typeof document !== 'undefined') mount(document, window.location, window.fetch.bind(window));
