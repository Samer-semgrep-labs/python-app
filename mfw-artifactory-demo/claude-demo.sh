#!/usr/bin/env bash
# Launch Claude Code in a throwaway project and ask it to install packages from
# Artifactory, so the audience watches Semgrep MFW block the malicious one.
#
#   ./claude-demo.sh          # interactive session, prompt pre-filled from claude-demo-prompt.md
#   ./claude-demo.sh --print  # non-interactive run, prints Claude's final answer (good for a dry run)
#
# pip inside the session resolves from the Artifactory virtual repo via
# PIP_INDEX_URL / UV_DEFAULT_INDEX, so the token never appears in the prompt.
set -euo pipefail
cd "$(dirname "$0")"
. ./config.sh
require_creds
command -v claude >/dev/null || { echo "claude CLI not found"; exit 1; }

# MFW's proxy env + shims (normally already set by your shell rc)
MFW_SHIMS="$HOME/.semgrep/mfw/shims"
[ -n "${HTTPS_PROXY:-}" ] || . "$HOME/.semgrep/mfw/rc-setup.sh"
mfw config targets 2>/dev/null | grep -q "${JFROG_URL#https://}" || {
  echo "MFW is not gating ${JFROG_URL#https://}; add it first (see README, 'MFW target')."; exit 1; }

INDEX=$(virtual_index_url)
export PIP_INDEX_URL="$INDEX" UV_DEFAULT_INDEX="$INDEX" PIP_DISABLE_PIP_VERSION_CHECK=1
PROMPT=$(cat claude-demo-prompt.md)

WORKDIR=$(mktemp -d "${TMPDIR:-/tmp}/mfw-guardian-demo.XXXXXX")
cd "$WORKDIR"
git init -q   # Guardian scans files in a git project
python3 -m venv .venv
# Shims first so `pip3` goes through MFW, then the venv so installs land there
# (avoids Homebrew's "externally-managed-environment" refusal).
export VIRTUAL_ENV="$WORKDIR/.venv" PATH="$MFW_SHIMS:$WORKDIR/.venv/bin:$PATH"

echo "Demo project:  $WORKDIR"
echo "Package index: $JFROG_URL/artifactory/api/pypi/$JFROG_VIRTUAL_REPO/simple"
echo "pip3:          $(command -v pip3) -> $(pip3 --version | awk '{print $4}')"
echo

if [ "${1:-}" = "--print" ]; then
  claude -p "$PROMPT"
else
  claude "$PROMPT"
fi

echo
echo "Demo project left at $WORKDIR (rm -rf it when done)."
