#!/usr/bin/env bash
# Deploys the Baupilot Appwrite backend to the self-hosted server (default https://api.mybaupilot.app/v1).
#
# Idempotent: creates the project on the first run, updates it on every later run.
#   1. sign in to the console with the operator account (self-hosted only: email + password)
#   2. create the project `projectId` from appwrite.config.json if it does not exist yet
#   3. register the Android (de.baupilot), Apple (de.baupilot.app) and web (links.mybaupilot.app) platforms;
#      the web platform lets Appwrite accept the invite/reset page URLs (backend/appwrite/sites, Cloudflare Pages)
#   4. push settings (services, auth methods), tables, buckets, teams and functions
#   5. optionally create/update the messaging providers `fcm`, `apns` and `smtp` when their secrets are set,
#      and point the project's own SMTP (invitation, verification, password mails) at the same SMTP account
#
# Environment (secrets never live in the repo; in CI they come from GitHub secrets):
#   APPWRITE_EMAIL, APPWRITE_PASSWORD   console account (required)
#   APPWRITE_ENDPOINT                   default: endpoint from appwrite.config.json
#   APPWRITE_ORGANIZATION_ID            console organization for a new project (default: the only/first one)
#   APPWRITE_CLI                        CLI command (default: appwrite)
#   BAUPILOT_LINKS_HOSTNAME             host of the invite/reset pages (default: links.mybaupilot.app)
#   FCM_SERVICE_ACCOUNT_JSON            optional: creates/updates provider `fcm`
#   APNS_AUTH_KEY, APNS_AUTH_KEY_ID, APNS_TEAM_ID, APNS_SANDBOX (true|false)
#                                       optional: creates/updates provider `apns` (bundle de.baupilot.app)
#   SMTP_USERNAME, SMTP_PASSWORD        optional: creates/updates e-mail provider `smtp` (firm-mail, welcome-mail)
#                                       and the project SMTP (invitation, verification, recovery);
#   SMTP_HOST, SMTP_PORT, SMTP_FROM_EMAIL, SMTP_FROM_NAME
#                                       defaults: smtp-relay.brevo.com, 587 (STARTTLS), invite@mybaupilot.app, Baupilot
#   ANTHROPIC_API_KEY                   optional: secret variable of the function `offer-analysis` (reads offer PDFs)
#   DRY_RUN=1                           print the commands instead of running them (no network)
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
CONFIG="$ROOT/appwrite.config.json"
CLI="${APPWRITE_CLI:-appwrite}"

ANDROID_PACKAGE="de.baupilot"
APPLE_BUNDLE_ID="de.baupilot.app"
# Host of the static pages in backend/appwrite/sites (invite/, reset/), served by Cloudflare Pages.
LINKS_HOSTNAME="${BAUPILOT_LINKS_HOSTNAME:-links.mybaupilot.app}"

json_get() { node -e 'const c=require(process.argv[1]);process.stdout.write(String(c[process.argv[2]]??""))' "$CONFIG" "$1"; }

PROJECT_ID="$(json_get projectId)"
PROJECT_NAME="$(json_get projectName)"
ENDPOINT="${APPWRITE_ENDPOINT:-$(json_get endpoint)}"

log() { printf '\n==> %s\n' "$*"; }

# Runs the CLI from the config folder so it picks up appwrite.config.json. Secrets are passed as arguments
# only where the CLI offers no other way; the CLI redacts them in its own output.
aw() {
  if [[ "${DRY_RUN:-}" == 1 ]]; then
    printf '[dry-run] appwrite'; printf ' %q' "$@" | sed -E 's/(--(password|auth-key|service-account-json|value)) [^ ]+/\1 ***/g'; echo
    return 0
  fi
  # The CLI can print "✗ Error" for one resource (e.g. a bucket) and still exit 0; treat that as a failure.
  local out
  out="$(mktemp)"
  (cd "$ROOT" && "$CLI" "$@") 2>&1 | tee "$out"
  local rc=${PIPESTATUS[0]}
  if [[ $rc -ne 0 ]] || grep -q '✗' "$out"; then
    rm -f "$out"
    echo "::error::appwrite $1 ${2:-} failed" >&2
    return 1
  fi
  rm -f "$out"
}

# True when the command succeeds (used for "does it exist?" checks).
exists() {
  [[ "${DRY_RUN:-}" == 1 ]] && return 1
  (cd "$ROOT" && "$CLI" "$@" >/dev/null 2>&1)
}

: "${APPWRITE_EMAIL:?APPWRITE_EMAIL is not set}"
: "${APPWRITE_PASSWORD:?APPWRITE_PASSWORD is not set}"

log "Sign in to $ENDPOINT"
aw login --endpoint "$ENDPOINT" --email "$APPWRITE_EMAIL" --password "$APPWRITE_PASSWORD"

ORG_ID="${APPWRITE_ORGANIZATION_ID:-}"
if [[ -z "$ORG_ID" && "${DRY_RUN:-}" != 1 ]]; then
  ORG_ID="$(cd "$ROOT" && "$CLI" list-organizations --raw | node -e '
    let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{
      const r=JSON.parse(s);const list=r.teams??r.organizations??(Array.isArray(r)?r:[]);
      if(!list.length){console.error("no organization found for this account");process.exit(1)}
      if(list.length>1)console.error(`several organizations, using ${list[0].$id}; set APPWRITE_ORGANIZATION_ID to choose`);
      process.stdout.write(list[0].$id)})')"
fi
ORG_ID="${ORG_ID:-<organization>}"

log "Project $PROJECT_ID ($PROJECT_NAME) in organization $ORG_ID"
if exists organization get-project --organization-id "$ORG_ID" --project-id "$PROJECT_ID"; then
  echo "exists"
else
  aw organization create-project --organization-id "$ORG_ID" --project-id "$PROJECT_ID" --name "$PROJECT_NAME"
fi

log "Platforms"
if exists project get-platform --project-id "$PROJECT_ID" --platform-id android; then
  aw project update-android-platform --project-id "$PROJECT_ID" --platform-id android --name "Baupilot Android" --application-id "$ANDROID_PACKAGE"
else
  aw project create-android-platform --project-id "$PROJECT_ID" --platform-id android --name "Baupilot Android" --application-id "$ANDROID_PACKAGE"
fi
if exists project get-platform --project-id "$PROJECT_ID" --platform-id ios; then
  aw project update-apple-platform --project-id "$PROJECT_ID" --platform-id ios --name "Baupilot iOS" --bundle-identifier "$APPLE_BUNDLE_ID"
else
  aw project create-apple-platform --project-id "$PROJECT_ID" --platform-id ios --name "Baupilot iOS" --bundle-identifier "$APPLE_BUNDLE_ID"
fi
if exists project get-platform --project-id "$PROJECT_ID" --platform-id links; then
  aw project update-web-platform --project-id "$PROJECT_ID" --platform-id links --name "Baupilot Links" --hostname "$LINKS_HOSTNAME"
else
  aw project create-web-platform --project-id "$PROJECT_ID" --platform-id links --name "Baupilot Links" --hostname "$LINKS_HOSTNAME"
fi

log "Settings (services, auth methods)"
aw push settings --force

log "Tables, buckets, teams"
aw push table --all --force
aw push bucket --all --force
aw push team --all --force

# Variables take effect with a deployment, so the key is set before the functions are pushed (when the function exists).
set_anthropic_key() {
  log "Function variable ANTHROPIC_API_KEY (offer-analysis)"
  aw functions "$1-variable" --function-id offer-analysis --variable-id anthropic-api-key \
    --key ANTHROPIC_API_KEY --value "$ANTHROPIC_API_KEY" --secret
}
if [[ -z "${ANTHROPIC_API_KEY:-}" ]]; then
  log "Function variable ANTHROPIC_API_KEY skipped (not set): offer-analysis stays idle"
elif exists functions get-variable --function-id offer-analysis --variable-id anthropic-api-key; then
  set_anthropic_key update
elif exists functions get --function-id offer-analysis; then
  set_anthropic_key create
fi

log "Functions (waits for the builds)"
aw push function --all --force

if [[ -n "${FCM_SERVICE_ACCOUNT_JSON:-}" ]]; then
  log "Messaging provider fcm"
  if exists messaging get-provider --provider-id fcm; then
    aw messaging update-fcm-provider --provider-id fcm --name FCM --enabled --service-account-json "$FCM_SERVICE_ACCOUNT_JSON"
  else
    aw messaging create-fcm-provider --provider-id fcm --name FCM --enabled --service-account-json "$FCM_SERVICE_ACCOUNT_JSON"
  fi
else
  log "Messaging provider fcm skipped (FCM_SERVICE_ACCOUNT_JSON not set)"
fi

if [[ -n "${APNS_AUTH_KEY:-}" && -n "${APNS_AUTH_KEY_ID:-}" && -n "${APNS_TEAM_ID:-}" ]]; then
  log "Messaging provider apns"
  sandbox=()
  [[ "${APNS_SANDBOX:-true}" == true ]] && sandbox=(--sandbox)
  verb=create
  exists messaging get-provider --provider-id apns && verb=update
  aw messaging "$verb-apns-provider" --provider-id apns --name APNs --enabled "${sandbox[@]}" \
    --auth-key "$APNS_AUTH_KEY" --auth-key-id "$APNS_AUTH_KEY_ID" --team-id "$APNS_TEAM_ID" --bundle-id "$APPLE_BUNDLE_ID"
else
  log "Messaging provider apns skipped (APNS_AUTH_KEY, APNS_AUTH_KEY_ID, APNS_TEAM_ID not all set)"
fi

# One SMTP account serves both senders: the Messaging provider `smtp` (firm-mail, welcome-mail) and the
# project's own SMTP, which Appwrite uses for its own mails (invitation, verification, recovery) instead of the
# server-wide _APP_SMTP_*. Port 587 with `tls` is STARTTLS.
if [[ -n "${SMTP_USERNAME:-}" && -n "${SMTP_PASSWORD:-}" ]]; then
  smtp_host="${SMTP_HOST:-smtp-relay.brevo.com}"
  smtp_port="${SMTP_PORT:-587}"
  smtp_from="${SMTP_FROM_EMAIL:-invite@mybaupilot.app}"
  smtp_name="${SMTP_FROM_NAME:-Baupilot}"
  log "Messaging provider smtp"
  verb=create
  exists messaging get-provider --provider-id smtp && verb=update
  aw messaging "$verb-smtp-provider" --provider-id smtp --name SMTP --enabled \
    --host "$smtp_host" --port "$smtp_port" --encryption tls \
    --username "$SMTP_USERNAME" --password "$SMTP_PASSWORD" \
    --from-email "$smtp_from" --from-name "$smtp_name"
  log "Project SMTP (invitation, verification, recovery mails)"
  aw project update-smtp --project-id "$PROJECT_ID" --enabled \
    --host "$smtp_host" --port "$smtp_port" --secure tls \
    --username "$SMTP_USERNAME" --password "$SMTP_PASSWORD" \
    --sender-email "$smtp_from" --sender-name "$smtp_name"
else
  log "SMTP skipped (SMTP_USERNAME, SMTP_PASSWORD not both set): firm-mail and welcome-mail send nothing; invitation, verification and recovery mails fall back to the server's _APP_SMTP_*"
fi

if [[ -n "${ANTHROPIC_API_KEY:-}" ]] && ! exists functions get-variable --function-id offer-analysis --variable-id anthropic-api-key; then
  # The function was new before this run: its deployment needs the variable, so build it again.
  set_anthropic_key create
  log "Functions again (offer-analysis has its key now)"
  aw push function --all --force
fi
if [[ -n "${ANTHROPIC_API_KEY:-}" ]]; then
  if exists functions get-variable --function-id offer-analysis --variable-id anthropic-api-key; then
    log "offer-analysis has its key"
  else
    log "offer-analysis has no key after the push"; exit 1
  fi
fi

log "Done: $ENDPOINT project $PROJECT_ID"
