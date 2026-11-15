#!/usr/bin/env bash
# Download every package in packages.txt from public PyPI into ./packages.
# Uses curl against the PyPI JSON API on purpose, so the MFW pip/uv shims
# don't block the download before the Artifactory part of the demo.
# Prefers a pure-python wheel, falls back to the sdist.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p packages

sed -e 's/#.*//' -e '/^[[:space:]]*$/d' packages.txt | while read -r spec; do
  name=${spec%%==*}; version=${spec##*==}
  url=$(curl -fsS "https://pypi.org/pypi/$name/$version/json" | python3 -c '
import sys, json
urls = json.load(sys.stdin)["urls"]
wheels = [u for u in urls if u["filename"].endswith("-none-any.whl")]
sdists = [u for u in urls if u["packagetype"] == "sdist"]
print((wheels or sdists)[0]["url"])')
  file="packages/$(basename "$url")"
  if [ -f "$file" ]; then echo "have  $file"; continue; fi
  curl -fsSL -o "$file" "$url" && echo "got   $file"
done
