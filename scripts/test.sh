#!/usr/bin/env bash
# Runs `swift test`. Under Command Line Tools only, Swift Testing isn't on the default
# search paths, so this adds the framework and rpath flags it needs. With Xcode
# selected (as on CI runners), plain `swift test` already finds it.
# Extra args pass through (e.g. --filter X, --disable-sandbox).
set -euo pipefail

DEV_DIR="$(xcode-select -p 2>/dev/null || true)"

if [[ "$DEV_DIR" == */CommandLineTools ]]; then
    D="$DEV_DIR/Library/Developer"
    exec swift test \
        -Xswiftc -F -Xswiftc "$D/Frameworks" \
        -Xlinker -F -Xlinker "$D/Frameworks" \
        -Xlinker -rpath -Xlinker "$D/Frameworks" \
        -Xlinker -rpath -Xlinker "$D/usr/lib" \
        "$@"
fi

exec swift test "$@"
