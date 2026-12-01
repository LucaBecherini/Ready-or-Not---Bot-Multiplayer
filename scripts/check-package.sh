#!/bin/sh
# Verifies the release package layout and the version placeholders.
# Single source for the check used by `make ci-check` and by CI (ci.yml).
# Usage: scripts/check-package.sh [package-dir]   (default: RoN-Bot-Multiplayer-package)
set -eu

PKG_DIR="${1:-RoN-Bot-Multiplayer-package}"
fail=0

# Files the ZIP must contain: the user guide, the license, the mod itself and
# the bundled UE4SS runtime.
for f in \
    "$PKG_DIR/README.md" \
    "$PKG_DIR/LICENSE" \
    "$PKG_DIR/RoN-Bot-Multiplayer/enabled.txt" \
    "$PKG_DIR/RoN-Bot-Multiplayer/Scripts/main.lua" \
    "$PKG_DIR/ue4ss-runtime/dwmapi.dll" \
    "$PKG_DIR/ue4ss-runtime/ue4ss/UE4SS.dll"; do
    if [ ! -f "$f" ]; then
        echo "error: missing $f" >&2
        fail=1
    fi
done

# CI replaces the 0.0.0-dev placeholder with the release version while packaging:
# if it is gone from a source file, the version stamp would silently be skipped.
for f in "$PKG_DIR/RoN-Bot-Multiplayer/Scripts/main.lua" "$PKG_DIR/README.md"; do
    if [ -f "$f" ] && ! grep -q '0\.0\.0-dev' "$f"; then
        echo "error: version placeholder 0.0.0-dev missing in $f" >&2
        fail=1
    fi
done

if [ "$fail" -ne 0 ]; then
    exit 1
fi
echo "package files and version placeholders: ok"
