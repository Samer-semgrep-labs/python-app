#!/usr/bin/env bash
#
# demo.sh — one-shot: reset the repo to its pristine baseline, then start the app.
#
# Run this before each customer demo. It:
#   1. Reverts every tracked file (code edits + app/test.db) back to the
#      `demo-baseline` tag.
#   2. Removes stray untracked demo artifacts (file uploads in app/Files,
#      __pycache__, scratch files, etc.).
#   3. PRESERVES the Python virtualenv (.venv), editor config (.vscode),
#      reset-demo.sh, and this script.
#   4. Stops any app already listening on the port, then launches a fresh
#      Flask/Tornado app on http://localhost:5050.
#
# Usage:
#   ./demo.sh              # prompt before discarding local changes, then start
#   ./demo.sh -y           # skip the confirmation prompt
#   ./demo.sh --no-reset   # skip the reset, just start the app
#
# It never touches your git remote and never pushes anything.
#
# To advance the baseline later (e.g. after improving the demo):
#   git tag -f demo-baseline HEAD
#
set -euo pipefail

# Always operate from the repo root, regardless of where this is invoked.
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && git rev-parse --show-toplevel)"
cd "$REPO_ROOT"

BASELINE="demo-baseline"
APP_PORT="${APP_PORT:-5050}"

SKIP_RESET=false
ASSUME_YES=false
for arg in "$@"; do
  case "$arg" in
    -y|--yes)    ASSUME_YES=true ;;
    --no-reset)  SKIP_RESET=true ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

# ---------------------------------------------------------------------------
# 1. Reset to the pristine demo baseline.
# ---------------------------------------------------------------------------
if [[ "$SKIP_RESET" == false ]]; then
  if ! git rev-parse -q --verify "refs/tags/${BASELINE}" >/dev/null; then
    echo "ERROR: tag '${BASELINE}' not found. Create it on a clean checkout with:" >&2
    echo "  git tag -f ${BASELINE} HEAD" >&2
    exit 1
  fi

  echo "This will discard ALL local changes and reset the repo to '${BASELINE}' ($(git rev-parse --short ${BASELINE}))."
  echo "Your .venv, .vscode, reset-demo.sh, and demo.sh will be kept."
  if [[ "$ASSUME_YES" == false ]]; then
    read -r -p "Proceed? [y/N] " reply
    case "$reply" in
      [yY]|[yY][eE][sS]) ;;
      *) echo "Aborted."; exit 0 ;;
    esac
  fi

  # Revert tracked files (code edits + test.db) to the baseline.
  git reset --hard "${BASELINE}"

  # Remove untracked demo artifacts, but keep the venv, editor config, and scripts.
  git clean -fd \
    -e .venv \
    -e .vscode \
    -e reset-demo.sh \
    -e demo.sh \
    -e demo-prs.sh

  echo
  echo "Repo is back to the pristine demo baseline:"
  git status --short --branch
  echo
fi

# ---------------------------------------------------------------------------
# 2. Kill any app already listening on the port.
# ---------------------------------------------------------------------------
EXISTING_PIDS="$(lsof -ti "tcp:${APP_PORT}" -sTCP:LISTEN 2>/dev/null || true)"
if [[ -n "$EXISTING_PIDS" ]]; then
  echo "Stopping existing app on port ${APP_PORT} (PID(s): ${EXISTING_PIDS//$'\n'/ })..."
  # shellcheck disable=SC2086
  kill $EXISTING_PIDS 2>/dev/null || true

  # Give it a moment to exit, then force-kill anything still holding the port.
  for _ in 1 2 3 4 5; do
    EXISTING_PIDS="$(lsof -ti "tcp:${APP_PORT}" -sTCP:LISTEN 2>/dev/null || true)"
    [[ -z "$EXISTING_PIDS" ]] && break
    sleep 0.5
  done
  if [[ -n "$EXISTING_PIDS" ]]; then
    echo "Force-killing stubborn process(es): ${EXISTING_PIDS//$'\n'/ }"
    # shellcheck disable=SC2086
    kill -9 $EXISTING_PIDS 2>/dev/null || true
  fi
fi

# ---------------------------------------------------------------------------
# 3. Start the app.
# ---------------------------------------------------------------------------
VENV_PYTHON="$REPO_ROOT/app/.venv/bin/python"
if [[ ! -x "$VENV_PYTHON" ]]; then
  echo "ERROR: virtualenv python not found at $VENV_PYTHON" >&2
  echo "The .venv should be preserved across resets; rebuild it if it's truly gone." >&2
  exit 1
fi

echo "Starting app on http://localhost:${APP_PORT} (Ctrl-C to stop)..."
cd "$REPO_ROOT/app"
exec env APP_PORT="$APP_PORT" "$VENV_PYTHON" app.py
