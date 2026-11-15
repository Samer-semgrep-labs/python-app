#!/usr/bin/env bash
# Upload everything in ./packages to an Artifactory PyPI *local* repo.
#
#   JFROG_URL=https://<instance>.jfrog.io JFROG_USER=... JFROG_TOKEN=... ./upload.sh            # list PyPI repos
#   JFROG_URL=https://<instance>.jfrog.io JFROG_USER=... JFROG_TOKEN=... ./upload.sh <repo-key> # upload
#
# Credentials come from the environment only; never put them in this file.
set -euo pipefail
: "${JFROG_URL:?set JFROG_URL, e.g. https://trial1hj39q.jfrog.io}"
: "${JFROG_USER:?set JFROG_USER}" "${JFROG_TOKEN:?set JFROG_TOKEN}"
URL="${JFROG_URL%/}"
cd "$(dirname "$0")"

if [ $# -eq 0 ]; then
  curl -fsS -u "$JFROG_USER:$JFROG_TOKEN" "$URL/artifactory/api/repositories?packageType=pypi"
  echo; echo "Re-run with the LOCAL repo key as the argument."
  exit 0
fi

REPO="$1"
failed=0
for f in packages/*.whl packages/*.tar.gz; do
  [ -e "$f" ] || continue
  file=$(basename "$f")
  # PEP 503 normalized project name, used as the folder in the repo
  name=$(echo "$file" | sed -E 's/-[0-9].*//' | tr 'A-Z' 'a-z' | sed -E 's/[-_.]+/-/g')
  code=$(curl -sS -o /dev/null -w '%{http_code}' -u "$JFROG_USER:$JFROG_TOKEN" \
    -T "$f" "$URL/artifactory/$REPO/$name/$file")
  echo "$code  $file"
  case "$code" in 200|201) ;; *) failed=1 ;; esac
done

echo "Reindexing $REPO..."
curl -sS -u "$JFROG_USER:$JFROG_TOKEN" -X POST "$URL/artifactory/api/pypi/$REPO/reindex"; echo
exit $failed
