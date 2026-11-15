#!/usr/bin/env bash
# Try to pull each package in packages.txt from Artifactory through the MFW-shimmed pip3.
# Uses `pip3 download --no-deps` so nothing is installed into any environment.
#
#   JFROG_URL=... JFROG_USER=... JFROG_TOKEN=... ./test-install.sh <repo-key>
#
# <repo-key> is the repo pip should resolve from (usually the virtual repo).
set -uo pipefail
: "${JFROG_URL:?set JFROG_URL}" "${JFROG_USER:?set JFROG_USER}" "${JFROG_TOKEN:?set JFROG_TOKEN}"
REPO="${1:?usage: $0 <repo-key>}"
cd "$(dirname "$0")"

host=${JFROG_URL#https://}; host=${host%/}
user=$(python3 -c 'import sys, urllib.parse; print(urllib.parse.quote(sys.argv[1], safe=""))' "$JFROG_USER")
INDEX="https://$user:$JFROG_TOKEN@$host/artifactory/api/pypi/$REPO/simple"

echo "pip3 resolves to: $(command -v pip3)   (should be the MFW shim)"
out=$(mktemp -d)
sed -e 's/#.*//' -e '/^[[:space:]]*$/d' packages.txt | while read -r spec; do
  if pip3 download --no-deps --no-cache-dir -q -d "$out" --index-url "$INDEX" "$spec" >/dev/null 2>&1; then
    echo "ALLOWED  $spec"
  else
    echo "BLOCKED  $spec   (or failed — rerun without -q to see why)"
  fi
done
rm -rf "$out"
