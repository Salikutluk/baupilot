// Invitation page (M10 S1): Appwrite's team invitation mail links here with
// `?teamId=…&membershipId=…&userId=…&secret=…`; the page hands the parameters to the app (`baupilot://invite?…`),
// which accepts the invitation (Teams.updateMembershipStatus) and joins the project. No build step, testable in Node.

export const APP_LINK = 'baupilot://invite';
const KEYS = ['teamId', 'membershipId', 'userId', 'secret'];

/** The app link for the invitation parameters, or null when one is missing or the team is no project team. */
export function appLink(search) {
  const params = new URLSearchParams(search);
  if (!KEYS.every((k) => params.get(k)) || !params.get('teamId').startsWith('p-')) return null;
  return `${APP_LINK}?${new URLSearchParams(KEYS.map((k) => [k, params.get(k)]))}`;
}

/** Browser wiring; does nothing under Node. */
export function mount(doc, location) {
  const open = doc.getElementById('open');
  const message = doc.getElementById('message');
  const link = appLink(location.search);
  if (!link) {
    open.hidden = true;
    message.textContent = 'Der Link ist unvollständig. Bitte öffnen Sie ihn direkt aus der E-Mail.';
    return;
  }
  open.href = link;
  location.href = link;
}

if (typeof document !== 'undefined') mount(document, window.location);
