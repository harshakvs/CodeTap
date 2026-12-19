#!/bin/bash
set -eu
# Optional, user-level registration. No changes to browser settings or extensions.
host="io.github.harshakvs.codesprig"
dir="$HOME/Library/Application Support/Google/Chrome/NativeMessagingHosts"
app="${1:-/Applications/CodeSprig.app}"
binary="$app/Contents/MacOS/CodeSprig"
if [[ "$app" != /* || ! -x "$binary" ]]; then
    echo "Pass the absolute path of your installed CodeSprig.app" >&2
    exit 1
fi
mkdir -p "$dir"
file="$dir/$host.json"
temp="$(mktemp "$dir/.codesprig.XXXXXX")"
plutil -create xml1 "$temp"
plutil -insert name -string "$host" "$temp"
plutil -insert description -string "CodeSprig picker" "$temp"
plutil -insert path -string "$binary" "$temp"
plutil -insert type -string stdio "$temp"
plutil -insert allowed_origins -json '["chrome-extension://dknbeildjobegmpknjcjdblnjpnljjfb/"]' "$temp"
plutil -convert json "$temp"
mv "$temp" "$file"
echo "Registered $file"
echo "In chrome://extensions, choose Load unpacked and select the Chrome folder."
