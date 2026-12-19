#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
app=".build/CodeTap.app"
binary="$app/Contents/MacOS/CodeTap"
mkdir -p "$app/Contents/"{Resources,MacOS} .build/CodeTap.iconset
cp Info.plist "$app/Contents/"
Scripts/swiftc.sh Scripts/Icon.swift -o .build/icon
.build/icon
iconutil -c icns .build/CodeTap.iconset -o "$app/Contents/Resources/CodeTap.icns"
if [[ "${1:-}" == --universal ]]; then
    for target in arm64 x86_64; do
        ARCH="$target" Scripts/swiftc.sh -O -whole-module-optimization Sources/*.swift -o ".build/CodeTap-$target"
    done
    lipo -create .build/CodeTap-{arm64,x86_64} -output "$binary"
else
    Scripts/swiftc.sh -O -whole-module-optimization Sources/*.swift -o "$binary"
fi
# Synced build folders can inherit Finder metadata rejected by codesign.
xattr -d com.apple.FinderInfo "$app" 2>/dev/null || true
codesign --force --options runtime --sign "${SIGN_IDENTITY:--}" "$app"
codesign --verify --strict "$app"
echo "Built $app"
