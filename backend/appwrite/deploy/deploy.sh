#!/usr/bin/env bash
# Deploys the Baupilot Appwrite backend to the self-hosted server (default https://api.mybaupilot.app/v1).
#
# Idempotent: creates the project on the first run, updates it on every later run.
#   1. sign in to the console with the operator account (self-hosted only: email + password)
#   2. create the project `projectId` from appwrite.config.json if it does not exist yet
#   3. register the Android (de.baupilot) and Apple (de.baupilot.app) platforms
#   4. push settings (services, auth methods), tables, buckets, teams and functions
#   5. optionally create/update the messaging providers `fcm` and `apns` when their secrets are set
#
# Environment (secrets never live in the repo; in CI they come from GitHub secrets):
#   APPWRITE_EMAIL, APPWRITE_PASSWORD   console account (required)
#   APPWRITE_ENDPOINT                   default: endpoint from appwrite.config.json
#   APPWRITE_ORGANIZATION_ID            console organization for a new project (default: the only/first one)
#   APPWRITE_CLI                        CLI command (default: appwrite)
#   FCM_SERVICE_ACCOUNT_JSON            optional: creates/updates provider `fcm`
#   APNS_AUTH_KEY, APNS_AUTH_KEY_ID, APNS_TEAM_ID, APNS_SANDBOX (true|false)
#                                       optional: creates/updates provider `apns` (bundle de.baupilot.app)
#   APPLE_OAUTH_SERVICE_ID, APPLE_OAUTH_KEY_ID, APPLE_OAUTH_TEAM_ID, APPLE_OAUTH_P8
#                                       optional: enables Sign in with Apple (iOS)
#   GOOGLE_OAUTH_CLIENT_ID, GOOGLE_OAUTH_CLIENT_SECRET
#                                       optional: enables Google sign-in (Android)
#   DRY_RUN=1                           print the commands instead of running them (no network)
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
CONFIG="$ROOT/appwrite.config.json"
CLI="${APPWRITE_CLI:-appwrite}"

ANDROID_PACKAGE="de.baupilot"
APPLE_BUNDLE_ID="de.baupilot.app"

json_get() { node -e 'const c=require(process.argv[1]);process.stdout.write(String(c[process.argv[2]]??""))' "$CONFIG" "$1"; }

PROJECT_ID="$(json_get projectId)"
PROJECT_NAME="$(json_get projectName)"
ENDPOINT="${APPWRITE_ENDPOINT:-$(json_get endpoint)}"

log() { printf '\n==> %s\n' "$*"; }

# Runs the CLI from the config folder so it picks up appwrite.config.json. Secrets are passed as arguments
# only where the CLI offers no other way; the CLI redacts them in its own output.
aw() {
  if [[ "${DRY_RUN:-}" == 1 ]]; then
    local a mask=0 line='[dry-run] appwrite'
    for a in "$@"; do
      if [[ $mask == 1 ]]; then line+=' ***'; mask=0; continue; fi
      line+=" $(printf '%q' "$a")"
      case "$a" in --password|--auth-key|--service-account-json|--p-8-file|--client-secret) mask=1 ;; esac
    done
    echo "$line"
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

log "Settings (services, auth methods)"
aw push settings --force

log "Tables, buckets, teams"
aw push table --all --force
aw push bucket --all --force
aw push team --all --force

log "Functions (waits for the builds)"
aw push function --all --force

# OAuth sign-in: iOS uses Apple ("Mit Apple anmelden"), Android uses Google. Every OAuth provider is off until it
# has credentials; enabling one makes the server validate them, so a wrong secret fails the deploy here.
if [[ -n "${APPLE_OAUTH_SERVICE_ID:-}" && -n "${APPLE_OAUTH_KEY_ID:-}" && -n "${APPLE_OAUTH_TEAM_ID:-}" && -n "${APPLE_OAUTH_P8:-}" ]]; then
  log "OAuth provider apple"
  aw project update-o-auth-2-apple --project-id "$PROJECT_ID" --enabled \
    --service-id "$APPLE_OAUTH_SERVICE_ID" --key-id "$APPLE_OAUTH_KEY_ID" --team-id "$APPLE_OAUTH_TEAM_ID" \
    --p-8-file "$APPLE_OAUTH_P8"
else
  log "OAuth provider apple skipped (APPLE_OAUTH_SERVICE_ID, APPLE_OAUTH_KEY_ID, APPLE_OAUTH_TEAM_ID, APPLE_OAUTH_P8 not all set)"
fi

if [[ -n "${GOOGLE_OAUTH_CLIENT_ID:-}" && -n "${GOOGLE_OAUTH_CLIENT_SECRET:-}" ]]; then
  log "OAuth provider google"
  aw project update-o-auth-2-google --project-id "$PROJECT_ID" --enabled \
    --client-id "$GOOGLE_OAUTH_CLIENT_ID" --client-secret "$GOOGLE_OAUTH_CLIENT_SECRET"
else
  log "OAuth provider google skipped (GOOGLE_OAUTH_CLIENT_ID, GOOGLE_OAUTH_CLIENT_SECRET not all set)"
fi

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

log "Done: $ENDPOINT project $PROJECT_ID"
