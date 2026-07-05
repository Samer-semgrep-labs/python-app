#!/usr/bin/env bash
#
# demo-prs.sh — create / list / close the recurring set of Semgrep demo PRs.
#
# These mirror the "semgrep demo automation" PRs in ooo-gh/python-app. Each PR
# adds one timestamped file on its own branch that triggers a specific Semgrep
# finding type (SQLi, log injection, vulnerable/licensed deps, reachable SCA,
# a demo secret, and a "memory / safe-to-ignore" case).
#
# Usage:
#   ./demo-prs.sh create   # open a fresh set of 7 PRs (new timestamps each run)
#   ./demo-prs.sh list     # show the currently open demo PRs
#   ./demo-prs.sh close     # close all demo PRs and delete their branches
#   ./demo-prs.sh reset     # close the old set, then create a fresh one
#
# Demo PRs are identified by the marker line in their body, so `close` only
# ever touches PRs this script created — never your real PRs.
#
# Requires: gh (authenticated), git. Operates on the `origin` repo, base `main`.
#
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && git rev-parse --show-toplevel)"
cd "$REPO_ROOT"

REPO="$(gh repo view --json nameWithOwner -q .nameWithOwner)"
BASE_BRANCH="main"
MARKER="a pull request created by semgrep demo automation."
COMMIT_MSG="Add code examples."

# ---------------------------------------------------------------------------
# File templates. Each writes one demo file into a $TS-prefixed path.
# Quoted heredocs ('EOF') keep backticks / ${...} literal.
# ---------------------------------------------------------------------------

write_sqli() { # $1 = timestamp dir
  mkdir -p "src/$1"
  cat > "src/$1/assistant-fix-sqli-sequelize.ts" <<'EOF'
function getCriteria(query: any): string {
  return query.q === 'undefined' ? '' : query.q ?? '';
}

function fetchProducts(criteria: string) {
  const query = `
    SELECT * FROM Products
    WHERE ((name LIKE '%${criteria}%' OR description LIKE '%${criteria}%') AND deletedAt IS NULL)
    ORDER BY name
  `;
  return models.sequelize.query(query);
}

function localizeProducts(req: Request, products: any[]): any[] {
  return products.map(product => ({
    ...product,
    name: req.__(product.name),
    description: req.__(product.description),
  }));
}

module.exports = function searchProducts() {
  return (req: Request, res: Response, next: NextFunction) => {
    const criteria = getCriteria(req.query);

    fetchProducts(criteria)
      .then(([products]: any) => {
        const localizedProducts = localizeProducts(req, products);
        res.json(utils.queryResultToJson(localizedProducts));
      })
      .catch((error: any) => {
        next(error.parent);
      });
  };
};
EOF
}

write_custom_message() {
  mkdir -p "src/$1"
  cat > "src/$1/assistant-fix-custom-message.java" <<'EOF'
package com.vogella.logger.test;

import java.io.IOException;
import java.util.logging.Level;
import java.util.logging.Logger;

import com.vogella.logger.MyLogger;

public class TestLog1 {
    private final static Logger log = Logger.getLogger(Logger.GLOBAL_LOGGER_NAME);
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        String param = request.getParameter("param");
        log.info("foo" + param + "bar");
        response.getWriter().append("Served at: ").append(request.getContextPath());
    }
}
EOF
}

write_license_comment() {
  mkdir -p "supply-chain/$1/license-comment"
  cat > "supply-chain/$1/license-comment/Pipfile.lock" <<'EOF'
{
    "default": {
        "certifi": {
            "version": "==2023.7.22"
        }
    },
    "develop": {}
}
EOF
}

write_license_block() {
  mkdir -p "supply-chain/$1/license-block"
  cat > "supply-chain/$1/license-block/package-lock.json" <<'EOF'
{
  "name": "examples",
  "lockfileVersion": 2,
  "requires": true,
  "packages": {
    "": {},
    "node_modules/license.js": {
      "version": "3.1.2",
      "license": "GPL-3.0"
    }
  },
  "dependencies": {
    "license.js": {
      "version": "3.1.2"
    }
  }
}
EOF
}

write_reachable() {
  mkdir -p "supply-chain/reachable/$1"
  cat > "supply-chain/reachable/$1/ssc-reachable-csharp-auth0.cs" <<'EOF'
using Auth0.AuthenticationApi;
using System;
using System.Threading.Tasks;

namespace r2cse.net
{
    public class TokenValidationService
    {
        private readonly AuthenticationApiClient _apiClient;

        public TokenValidationService(string domain)
        {
            _apiClient = new AuthenticationApiClient(new Uri($"https://{domain}"));
        }

        public async Task<bool> ValidateTokenAsync(string idToken)
        {
            return await new IdentityTokenValidator(_apiClient).ValidateAsync(idToken);
        }
    }

}
EOF
}

write_secrets() {
  mkdir -p "src/$1"
  cat > "src/$1/secrets-pr-validated.js" <<'EOF'

const fetch = require('node-fetch');

const SEMGREP_BASE_URL = 'https://semgrep.dev/api/'
const SEMGREP_APP_TOKEN = 'a5ce006ad4f8d5b84f16ea1d3bd0983d8bfc83d1450269eff32b521a745f7c4a'

// Function to fetch scan results from Semgrep API
async function getSemgrepScanResults(apiUrl, apiToken) {
  try {
    const response = await fetch(apiUrl, {
      method: 'GET',
      headers: {
        'Authorization': `Bearer ${apiToken}`,
        'Content-Type': 'application/json'
      }
    });

    if (!response.ok) {
      throw new Error(`Error: ${response.statusText}`);
    }

    const data = await response.json();
    return data;
  } catch (error) {
    console.error('Error fetching Semgrep scan results:', error);
  }
}

getSemgrepScanResults(apiUrl, SEMGREP_APP_TOKEN)
  .then(data => {
    console.log('Semgrep Scan Results:', JSON.stringify(data, null, 2));
  })
  .catch(error => {
    console.error('Error:', error);
  });
EOF
}

write_memory_safe() {
  mkdir -p "src/$1"
  cat > "src/$1/assistant-memory-safe.py" <<'EOF'
import io
import pickle
import boto3
import utils
from flask import request
from routing.upload.blueprint import blueprint

s3_client = boto3.client('s3')

def _unpickle_request_content():
    req_data = request.data
    sanitized_data = utils.clean(req_data)
    return pickle.loads(sanitized_data)

def _upload_to_s3(data):
    byte_data = io.BytesIO(data)
    s3_client.upload_fileobj(byte_data, 'foo', 'bar')

@blueprint.route('/upload', methods=['POST'])
def upload():
    unpickled_data = _unpickle_request_content()
    _upload_to_s3(unpickled_data)

    return 204
EOF
  cat > "src/$1/no-assistant-memory.js" <<'EOF'
const express = require('express');
const request = require('request');
const util = require('util');

const app = express();
app.use(express.json());

app.post('/proxy', (req, res) => {
  const { url } = req.query;

  const errorResponse = util.validateProxyRequest(url, res);
  if (errorResponse) {
    return errorResponse;
  }

  request.post(
    {
      url,
      headers: req.headers,
      body: req.body,
      json: true,
    },
    (error, response, body) => {
      if (error) {
        return res.status(500).send(`Request failed: ${error.message}`);
      }
      res.status(response.statusCode).send(body);
    }
  );
});

const PORT = 3000;
app.listen(PORT, () => {
  console.log(`Proxy server started. Listening on port ${PORT}`);
});
EOF
}

# slug | title | writer-function
DEMO_PRS=(
  "assistant-fix-sqli-sequelize|Assistant sqli fix suggestion|write_sqli"
  "assistant-fix-custom-message|Assistant custom message fix suggestion|write_custom_message"
  "add-dependency-certifi|Supply Chain license comment|write_license_comment"
  "add-dependency-license-js|Supply Chain license block|write_license_block"
  "add-ssc-reachable-csharp-auth0|Supply Chain block reachable finding|write_reachable"
  "add-secrets-pr-validated-example|Secrets validated pr comment|write_secrets"
  "assistant-memory-safe|Assistant memory safe to ignore|write_memory_safe"
)

# ---------------------------------------------------------------------------
# Commands
# ---------------------------------------------------------------------------

cmd_create() {
  git fetch origin "$BASE_BRANCH" -q
  local base i=0
  base="$(python3 -c 'import time;print(int(time.time()*1000))')"
  echo "Creating ${#DEMO_PRS[@]} demo PRs on $REPO (base ts $base)..."
  for entry in "${DEMO_PRS[@]}"; do
    i=$((i+1))
    local slug title writer ts branch
    IFS='|' read -r slug title writer <<< "$entry"
    ts=$((base+i))
    branch="$ts/$slug"
    git checkout "$BASE_BRANCH" -q
    git checkout -b "$branch" -q
    "$writer" "$ts"
    # Stage ONLY the demo paths — never `git add -A`, which would sweep in the
    # untracked app/.venv, demo.sh, reset-demo.sh, demo-prs.sh.
    git add -- src supply-chain
    git commit -q -m "$COMMIT_MSG"
    git push -u origin HEAD -q
    gh pr create --repo "$REPO" --base "$BASE_BRANCH" --head "$branch" \
      --title "$title" --body "$MARKER" >/dev/null
    echo "  ✓ $title  [$branch]"
  done
  git checkout "$BASE_BRANCH" -q
  echo "Done."
}

cmd_list() {
  gh pr list --repo "$REPO" --state open --search "$MARKER in:body" \
    --json number,title,headRefName \
    -q '.[] | "#\(.number)  \(.title)  [\(.headRefName)]"'
}

cmd_close() {
  local prs
  prs="$(gh pr list --repo "$REPO" --state open --search "$MARKER in:body" \
    --json number,headRefName -q '.[] | "\(.number) \(.headRefName)"')"
  if [[ -z "$prs" ]]; then echo "No open demo PRs to close."; return; fi
  while read -r num branch; do
    [[ -z "$num" ]] && continue
    gh pr close "$num" --repo "$REPO" --delete-branch >/dev/null 2>&1 \
      && echo "  ✓ closed #$num and deleted $branch" \
      || echo "  ! could not fully close #$num ($branch)"
  done <<< "$prs"
}

case "${1:-}" in
  create) cmd_create ;;
  list)   cmd_list ;;
  close)  cmd_close ;;
  reset)  cmd_close; cmd_create ;;
  *) echo "Usage: $0 {create|list|close|reset}" >&2; exit 2 ;;
esac
