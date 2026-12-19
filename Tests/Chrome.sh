#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
browser="${CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"
mkdir -p .build
profile="$(mktemp -d "$PWD/.build/chrome-test.XXXXXX")"
"$browser" --headless --disable-background-networking --no-first-run --disable-sync \
    --user-data-dir="$profile" --dump-dom "file://$PWD/Tests/Fields.html" > .build/fields.html
grep -Eo 'PASS [0-9]+ field checks' .build/fields.html
