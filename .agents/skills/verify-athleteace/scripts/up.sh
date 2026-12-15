#!/usr/bin/env bash
# Start an isolated AthleteAce server on a disposable lab database cloned from the seed template.
# Usage: up.sh [run-name] [port]   (defaults: verify_<timestamp>; PROFILE=happy_path)
# Without a port it takes the first free one from 3311 plus the clove clone's port offset.
set -euo pipefail
ROOT="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
NAME="${1:-verify_$(date +%Y%m%d%H%M%S)}"
PORT="${2:-}"
PROFILE="${PROFILE:-happy_path}"
DB="athlete_ace_lab_${NAME}"
RUN_DIR="$ROOT/tmp/verify/$NAME"
EVIDENCE="$ROOT/tmp/verify-evidence/$NAME"
cd "$ROOT"

[[ "$NAME" =~ ^[a-z0-9_]+$ ]] || { echo "run name must match [a-z0-9_]+" >&2; exit 2; }
if [[ -z "$PORT" ]]; then
  PORT=$((3311 + ${CLOVE_PORT_OFFSET:-0}))
  while lsof -nP -iTCP:"$PORT" -sTCP:LISTEN >/dev/null 2>&1; do PORT=$((PORT + 1)); done
fi
if lsof -nP -iTCP:"$PORT" -sTCP:LISTEN >/dev/null 2>&1; then
  echo "port $PORT is already in use; pass another port" >&2; exit 1
fi
mkdir -p "$RUN_DIR" "$EVIDENCE"
echo "$DB" > "$RUN_DIR/database"
echo "$PORT" > "$RUN_DIR/port"

echo "cloning $DB from the seed template ($PROFILE)..."
if ! mise exec -- ruby bin/lab create "$PROFILE" --name "$NAME" > "$RUN_DIR/lab.log" 2>&1; then
  tail -20 "$RUN_DIR/lab.log" >&2; exit 1
fi

ATHLETE_ACE_DEV_DATABASE="$DB" nohup mise exec -- ruby bin/rails server \
  -p "$PORT" -b 127.0.0.1 -P "$RUN_DIR/server.pid" > "$RUN_DIR/server.log" 2>&1 &

for _ in $(seq 1 120); do
  if curl -fsS "http://127.0.0.1:$PORT/" 2>/dev/null | grep -q "($DB)"; then
    echo "ready: http://127.0.0.1:$PORT  db=$DB  pid=$(cat "$RUN_DIR/server.pid")"
    echo "evidence: $EVIDENCE"
    exit 0
  fi
  sleep 1
done
echo "server did not serve the lab banner within 120s; see $RUN_DIR/server.log" >&2
tail -20 "$RUN_DIR/server.log" >&2
exit 1
