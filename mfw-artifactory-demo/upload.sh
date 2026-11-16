#!/usr/bin/env bash
# Upload everything in ./packages to the Artifactory PyPI *local* repo.
#
#   ./upload.sh            # upload to $JFROG_LOCAL_REPO (default from config.sh)
#   ./upload.sh <repo-key> # upload to another local repo
#   ./upload.sh --list     # list the PyPI repos on the instance
#
# Credentials come from the environment only; never put them in this file.
set -euo pipefail
cd "$(dirname "$0")"
. ./config.sh
require_creds

if [ "${1:-}" = "--list" ]; then
  curl -fsS -u "$JFROG_USER:$JFROG_TOKEN" "$JFROG_URL/artifactory/api/repositories?packageType=pypi"
  echo
  exit 0
fi

REPO="${1:-$JFROG_LOCAL_REPO}"
echo "Uploading to $JFROG_URL/artifactory/$REPO"
failed=0
for f in packages/*.whl packages/*.tar.gz; do
  [ -e "$f" ] || continue
  file=$(basename "$f")
  # PEP 503 normalized project name, used as the folder in the repo
  name=$(echo "$file" | sed -E 's/-[0-9].*//' | tr 'A-Z' 'a-z' | sed -E 's/[-_.]+/-/g')
  code=$(curl -sS -o /dev/null -w '%{http_code}' -u "$JFROG_USER:$JFROG_TOKEN" \
    -T "$f" "$JFROG_URL/artifactory/$REPO/$name/$file")
  echo "$code  $file"
  case "$code" in 200|201) ;; *) failed=1 ;; esac
done

echo "Reindexing $REPO..."
curl -sS -u "$JFROG_USER:$JFROG_TOKEN" -X POST "$JFROG_URL/artifactory/api/pypi/$REPO/reindex"; echo
exit $failed
