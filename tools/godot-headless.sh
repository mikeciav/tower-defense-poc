#!/usr/bin/env bash
# Runs Godot headless against this project. Fails on a non-zero exit code OR on
# error lines in the output, because Godot exits 0 even when a script fails to parse.
set -uo pipefail

GODOT="${GODOT:-godot}"
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
log="$(mktemp)"
trap 'rm -f "$log"' EXIT

"$GODOT" --headless --path "$REPO_ROOT" "$@" 2>&1 | tee "$log"
status=${PIPESTATUS[0]}

if [ "$status" -ne 0 ]; then
  echo "godot exited with status $status" >&2
  exit "$status"
fi
if grep -qE 'SCRIPT ERROR|Parse Error|^ERROR:' "$log"; then
  echo "godot reported errors (see output above)" >&2
  exit 1
fi
