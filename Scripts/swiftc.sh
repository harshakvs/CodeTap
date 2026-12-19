#!/bin/bash
set -eu
mkdir -p .build
args=(-module-cache-path "$PWD/.build/cache" -target "${ARCH:-$(uname -m)}-apple-macosx14.0" -swift-version 5)
# Some in-place Command Line Tools upgrades leave two identical definitions of
# SwiftBridging. Hide only the stale duplicate, only for this invocation.
include="$(xcode-select -p)/usr/include/swift"
if [[ -f "$include/bridging.modulemap" && -f "$include/module.modulemap" ]] && \
   cmp -s <(grep -v "^//" "$include/module.modulemap") <(grep -v "^//" "$include/bridging.modulemap"); then
    touch .build/empty.modulemap
    /usr/bin/plutil -create xml1 .build/overlay.json
    /usr/bin/plutil -insert version -integer 0 .build/overlay.json
    /usr/bin/plutil -insert roots -json '[{"type":"file"}]' .build/overlay.json
    /usr/bin/plutil -insert roots.0.name -string "$include/module.modulemap" .build/overlay.json
    /usr/bin/plutil -insert roots.0.external-contents -string "$PWD/.build/empty.modulemap" .build/overlay.json
    /usr/bin/plutil -convert json .build/overlay.json
    args+=(-vfsoverlay "$PWD/.build/overlay.json")
fi
exec xcrun swiftc "${args[@]}" "$@"
