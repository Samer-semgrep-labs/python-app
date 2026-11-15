#!/usr/bin/env bash
# Watches the project for .py/.ts/.js/.java/.go/.rb/.cs/.cpp/.c/.php file changes
# and runs Semgrep on the changed file, outputting results to a log file.

WORKSPACE="/Users/samerakkoub/semgrep/demos/github/python-app"
LOG="$WORKSPACE/.kiro/hooks/semgrep-watcher.log"
SEMGREP="/opt/homebrew/bin/semgrep"

echo "[$(date)] Semgrep watcher started" >> "$LOG"

/opt/homebrew/bin/fswatch -0 -e ".*" -i "\.(py|ts|js|java|go|rb|cs|cpp|c|php)$" "$WORKSPACE" | \
while IFS= read -r -d "" file; do
    # Skip hidden dirs, venv, node_modules, .git
    if echo "$file" | grep -qE '(\.git|\.venv|venv|node_modules|__pycache__)'; then
        continue
    fi
    echo "[$(date)] Scanning: $file" >> "$LOG"
    OUTPUT=$("$SEMGREP" scan --config=auto --json "$file" 2>/dev/null | python3 -c "
import json, sys
data = json.load(sys.stdin)
results = data.get('results', [])
file_path = '$file'
if not results:
    print(f'Semgrep: \u2705 no findings in {file_path}')
    sys.exit(0)
from collections import defaultdict
by_sev = defaultdict(list)
for r in results:
    sev = r['extra']['severity']
    rule = r['check_id'].split('.')[-1]
    line = r['start']['line']
    by_sev[sev].append(f'  L{line}: {rule}')
print(f'Semgrep: {len(results)} finding(s) in {file_path}')
for sev in ['CRITICAL', 'ERROR', 'WARNING', 'INFO']:
    if sev in by_sev:
        print(f'[{sev}]')
        for msg in by_sev[sev]: print(msg)
" 2>/dev/null)
    echo "$OUTPUT" >> "$LOG"
    echo "---" >> "$LOG"
done
