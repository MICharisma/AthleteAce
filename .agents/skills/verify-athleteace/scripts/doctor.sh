#!/usr/bin/env bash
# Read-only check that a verify instance is ours, up, and on its lab database.
# Usage: doctor.sh <run-name>
set -uo pipefail
ROOT="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
NAME="${1:?usage: doctor.sh <run-name>}"
RUN_DIR="$ROOT/tmp/verify/$NAME"
fail() { echo "FAIL: $*"; status=1; }
status=0
[[ -d "$RUN_DIR" ]] || { echo "FAIL: no run named $NAME under tmp/verify"; exit 1; }
DB="$(cat "$RUN_DIR/database")"; PORT="$(cat "$RUN_DIR/port")"
PID="$(cat "$RUN_DIR/server.pid" 2>/dev/null)"

if [[ -n "$PID" ]] && kill -0 "$PID" 2>/dev/null; then echo "ok: server pid $PID alive"; else fail "server pid ${PID:-?} not running"; fi
OWNER="$(lsof -nP -t -iTCP:"$PORT" -sTCP:LISTEN 2>/dev/null | head -1)"
[[ "$OWNER" == "$PID" ]] && echo "ok: port $PORT owned by our server" || fail "port $PORT owned by pid ${OWNER:-none}, expected $PID"
code="$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:$PORT/up")"
[[ "$code" == 200 ]] && echo "ok: /up 200" || fail "/up returned $code"
curl -fsS "http://127.0.0.1:$PORT/" 2>/dev/null | grep -q "($DB)" && echo "ok: pages render on $DB" || fail "home page does not show the lab banner for $DB"
psql -Atqc "select 1 from pg_database where datname='$DB'" postgres 2>/dev/null | grep -q 1 && echo "ok: database $DB exists" || fail "database $DB missing"
echo "git: $(git -C "$ROOT" rev-parse --short HEAD) $(git -C "$ROOT" status --porcelain | wc -l | tr -d ' ') uncommitted paths"
exit $status
