#!/usr/bin/env bash
# Runs Godot headless against this project. Fails on a non-zero exit code OR on
# error lines in the output, because Godot exits 0 even when a script fails to parse.
# A runtime error in a test skips its quit() and leaves Godot running, so each run
# is also killed after GODOT_TIMEOUT seconds.
set -uo pipefail

GODOT="${GODOT:-godot}"
GODOT_TIMEOUT="${GODOT_TIMEOUT:-60}"
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
log="$(mktemp)"
trap 'rm -f "$log"' EXIT

# perl's alarm survives exec, giving a portable timeout (macOS has no `timeout`).
perl -e 'alarm shift; exec @ARGV' "$GODOT_TIMEOUT" \
  "$GODOT" --headless --path "$REPO_ROOT" "$@" 2>&1 | tee "$log"
status=${PIPESTATUS[0]}

if [ "$status" -eq 142 ]; then
  echo "godot timed out after ${GODOT_TIMEOUT}s" >&2
  exit 1
fi
if [ "$status" -ne 0 ]; then
  echo "godot exited with status $status" >&2
  exit "$status"
fi
if grep -qE 'SCRIPT ERROR|Parse Error|^ERROR:' "$log"; then
  echo "godot reported errors (see output above)" >&2
  exit 1
fi
