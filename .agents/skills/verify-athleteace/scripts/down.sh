#!/usr/bin/env bash
# Stop the server this run started and drop its lab database. Evidence under tmp/verify-evidence/ is kept.
# Usage: down.sh <run-name>
set -uo pipefail
ROOT="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
NAME="${1:?usage: down.sh <run-name>}"
RUN_DIR="$ROOT/tmp/verify/$NAME"
cd "$ROOT"
PID="$(cat "$RUN_DIR/server.pid" 2>/dev/null)"
if [[ -n "$PID" ]] && kill -0 "$PID" 2>/dev/null; then
  kill "$PID"
  for _ in $(seq 1 20); do kill -0 "$PID" 2>/dev/null || break; sleep 0.5; done
  kill -0 "$PID" 2>/dev/null && kill -9 "$PID"
  echo "stopped server pid $PID"
fi
if [[ -f "$RUN_DIR/database" ]]; then
  mise exec -- ruby bin/lab drop "$NAME" && echo "dropped $(cat "$RUN_DIR/database")"
fi
rm -rf "$RUN_DIR"
echo "evidence kept: $ROOT/tmp/verify-evidence/$NAME"
