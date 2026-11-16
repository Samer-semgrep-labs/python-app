# Shared demo settings, sourced by the other scripts. Edit per customer, or
# override any of these with environment variables.
# Credentials (JFROG_USER, JFROG_TOKEN) are never stored here; export them yourself.

JFROG_URL="${JFROG_URL:-https://trial1hj39q.jfrog.io}"
JFROG_LOCAL_REPO="${JFROG_LOCAL_REPO:-semgrep-mfw-demo}"        # uploads go here
JFROG_VIRTUAL_REPO="${JFROG_VIRTUAL_REPO:-virtual-repo-mfw-demo}" # pip resolves from here
JFROG_URL="${JFROG_URL%/}"

require_creds() {
  : "${JFROG_USER:?export JFROG_USER first}" "${JFROG_TOKEN:?export JFROG_TOKEN first}"
}

# pip/uv index URL for the virtual repo, with credentials embedded.
virtual_index_url() {
  local host user
  host=${JFROG_URL#https://}
  user=$(python3 -c 'import sys, urllib.parse; print(urllib.parse.quote(sys.argv[1], safe=""))' "$JFROG_USER")
  echo "https://$user:$JFROG_TOKEN@$host/artifactory/api/pypi/$JFROG_VIRTUAL_REPO/simple"
}
