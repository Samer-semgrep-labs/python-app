#!/usr/bin/env bash
#
# reset-demo.sh — return this repo to its pristine demo baseline.
#
# Run this BEFORE (or after) each customer demo. It:
#   1. Reverts every tracked file — including app/test.db and any code you
#      edited live — back to the `demo-baseline` tag.
#   2. Removes stray untracked files created during the demo (file uploads
#      in app/Files, __pycache__, scratch files, etc.).
#   3. PRESERVES your Python virtualenv (.venv), editor config (.vscode),
#      and this script itself — so you never have to rebuild the env.
#
# It does NOT touch your git remote and never pushes anything.
#
# To advance the baseline later (e.g. after improving the demo):
#   git tag -f demo-baseline HEAD
#
set -euo pipefail

# Always operate from the repo root, regardless of where this is invoked.
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && git rev-parse --show-toplevel)"
cd "$REPO_ROOT"

BASELINE="demo-baseline"

if ! git rev-parse -q --verify "refs/tags/${BASELINE}" >/dev/null; then
  echo "ERROR: tag '${BASELINE}' not found. Create it on a clean checkout with:" >&2
  echo "  git tag -f ${BASELINE} HEAD" >&2
  exit 1
fi

echo "This will discard ALL local changes and reset the repo to '${BASELINE}' ($(git rev-parse --short ${BASELINE}))."
echo "Your .venv, .vscode, and reset-demo.sh will be kept."
if [[ "${1:-}" != "-y" && "${1:-}" != "--yes" ]]; then
  read -r -p "Proceed? [y/N] " reply
  case "$reply" in
    [yY]|[yY][eE][sS]) ;;
    *) echo "Aborted."; exit 0 ;;
  esac
fi

# 1. Revert tracked files (code edits + test.db) to the baseline.
git reset --hard "${BASELINE}"

# 2. Remove untracked demo artifacts, but keep the venv, editor config, and this script.
git clean -fd \
  -e .venv \
  -e .vscode \
  -e reset-demo.sh \
  -e demo.sh \
  -e demo-prs.sh

echo
echo "Done. Repo is back to the pristine demo baseline:"
git status --short --branch
