#!/usr/bin/env bash
# Try to pull each package in packages.txt from Artifactory through the MFW-shimmed pip3.
# Uses `pip3 download --no-deps` so nothing is installed into any environment.
#
#   ./test-install.sh            # resolve from $JFROG_VIRTUAL_REPO (default from config.sh)
#   ./test-install.sh <repo-key> # resolve from another repo
#
# BLOCKED = MFW refused the download. FAILED = something else went wrong (auth,
# missing package, build error); the reason is printed.
set -uo pipefail
cd "$(dirname "$0")"
. ./config.sh
require_creds
JFROG_VIRTUAL_REPO="${1:-$JFROG_VIRTUAL_REPO}"
INDEX=$(virtual_index_url)

echo "Index:            $JFROG_URL/artifactory/api/pypi/$JFROG_VIRTUAL_REPO/simple"
echo "pip3 resolves to: $(command -v pip3)   (should be the MFW shim)"
out=$(mktemp -d)
sed -e 's/#.*//' -e '/^[[:space:]]*$/d' packages.txt | while read -r spec; do
  log=$(pip3 download --no-deps --no-cache-dir --disable-pip-version-check \
        -d "$out" --index-url "$INDEX" "$spec" 2>&1)
  if [ $? -eq 0 ]; then
    echo "ALLOWED  $spec"
  elif echo "$log" | grep -q 'Blocked by the Semgrep malware firewall'; then
    echo "BLOCKED  $spec   ($(echo "$log" | grep -o 'Known malicious package [^ ]*' | head -1))"
  else
    echo "FAILED   $spec   ($(echo "$log" | grep -E '^ERROR' | tail -1 | cut -c1-150))"
  fi
done
rm -rf "$out"
