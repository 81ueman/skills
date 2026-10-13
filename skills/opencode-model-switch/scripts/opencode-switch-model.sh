#!/usr/bin/env bash
# opencode-switch-model.sh — switch the model of one or more RUNNING opencode
# sessions via the local opencode HTTP API (no session restart needed).
#
# Usage:
#   opencode-switch-model.sh --list
#   opencode-switch-model.sh --model <provider>/<model> [--variant <v>] <session-id>...
#   opencode-switch-model.sh --model <provider>/<model> --relay-workers <id>...
#
# Examples:
#   # every live relay worker in the current CWD's DB
#   opencode-switch-model.sh --model opencode-go/deepseek-v4.1-flash --all-live
#   # one session, with thinking level
#   opencode-switch-model.sh --model opencode-go/claude-haiku-5-5 --variant high ses_abc
#
# Notes:
#   - `id` sent in the body is the BARE model id (no provider prefix); the
#     provider goes in `providerID`. Passing a prefixed id double-prefixes it.
#   - opencode's config `"model"` only affects NEW sessions; use this for
#     sessions that are already running.
set -euo pipefail

list_sessions() {
  opencode api GET /api/session | python3 -c "
import json,sys
for x in json.load(sys.stdin)['data']:
    print(x['id'], '|', (x.get('title') or '')[:70])
"
}

show_model() {
  opencode api GET "/api/session/$1" | python3 -c "
import json,sys
d=json.load(sys.stdin)['data']; m=d.get('model') or {}
print(f\"{m.get('providerID')} / {m.get('id')}  variant={m.get('variant')}  outcome={d.get('outcome')}\")
"
}

MODEL=""; VARIANT=""; LIST=0; ALL_LIVE=0; RELAY_DB=""
SESSIONS=(); WORKERS=()
while [ $# -gt 0 ]; do
  case "$1" in
    --list) LIST=1; shift;;
    --all-live) ALL_LIVE=1; shift;;
    --model) MODEL="$2"; shift 2;;
    --variant) VARIANT="$2"; shift 2;;
    --relay-db) RELAY_DB="$2"; shift 2;;
    --relay-workers) shift; while [ $# -gt 0 ] && [[ "$1" != --* ]]; do WORKERS+=("$1"); shift; done;;
    -h|--help) sed -n '2,30p' "$0"; exit 0;;
    *) SESSIONS+=("$1"); shift;;
  esac
done

if [ "$LIST" = 1 ]; then list_sessions; exit 0; fi

if [ -n "$RELAY_DB" ]; then
  DB="$RELAY_DB"
else
  DB="$(ls .relay/state.db 2>/dev/null || echo "$HOME/ghq/github.com/81ueman/ishiul/.relay/state.db")"
fi

if [ "$ALL_LIVE" = 1 ]; then
  while IFS= read -r sid; do
    [ -n "$sid" ] && SESSIONS+=("$sid")
  done < <(sqlite3 "$DB" "select opencode_session_id from workers where retired_at is null and coalesce(opencode_session_id,'') != '';")
fi

for w in "${WORKERS[@]:-}"; do
  [ -z "$w" ] && continue
  sid="$(sqlite3 "$DB" "select opencode_session_id from workers where id='$w';")"
  [ -n "$sid" ] && SESSIONS+=("$sid")
done

[ "${#SESSIONS[@]}" -gt 0 ] || { echo "no sessions given (use --list or --all-live)" >&2; exit 2; }
[ -n "$MODEL" ] || { echo "--model <provider>/<model> is required" >&2; exit 2; }

PID="${MODEL%%/*}"; MID="${MODEL#*/}"
[ "$PID" != "$MODEL" ] || { echo "model must be <provider>/<model> (got '$MODEL')" >&2; exit 2; }

BODY="$(python3 -c "
import json,sys
d={'model':{'id':sys.argv[2],'providerID':sys.argv[1]}}
if sys.argv[3]: d['model']['variant']=sys.argv[3]
print(json.dumps(d))
" "$PID" "$MID" "$VARIANT")"

echo "switching ${#SESSIONS[@]} session(s) to $PID/$MID ${VARIANT:+variant=$VARIANT}"
for sid in "${SESSIONS[@]}"; do
  printf '%-34s ' "$sid"
  opencode api POST "/api/session/$sid/model" -d "$BODY" >/dev/null 2>&1 || true
  show_model "$sid"
done
