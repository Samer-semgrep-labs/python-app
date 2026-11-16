#!/usr/bin/env bash
# Download every package in packages.txt from public PyPI into ./packages.
# Uses curl with --noproxy on purpose: the demo malware fixture would otherwise be
# blocked by MFW here, before it ever reaches Artifactory. Nothing is installed.
# Prefers a pure-python wheel, falls back to the sdist.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p packages

sed -e 's/#.*//' -e '/^[[:space:]]*$/d' packages.txt | while read -r spec; do
  name=${spec%%==*}; version=${spec##*==}
  url=$(curl --noproxy '*' -fsS "https://pypi.org/pypi/$name/$version/json" | python3 -c '
import sys, json
urls = json.load(sys.stdin)["urls"]
wheels = [u for u in urls if u["filename"].endswith("-none-any.whl")]
sdists = [u for u in urls if u["packagetype"] == "sdist"]
print((wheels or sdists)[0]["url"])')
  file="packages/$(basename "$url")"
  if [ -f "$file" ]; then echo "have  $file"; continue; fi
  curl --noproxy '*' -fsSL -o "$file" "$url" && echo "got   $file"
done
