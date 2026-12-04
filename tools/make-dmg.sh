#!/bin/zsh
# Builds a compressed DMG holding the app and an Applications alias.
#   make-dmg.sh App.app Out.dmg
set -euo pipefail
APP="${1:A}"; DMG="${2:A}"
NAME="$(basename "$APP" .app)"
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
/usr/bin/ditto "$APP" "$STAGE/$NAME.app"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname "$NAME" -srcfolder "$STAGE" -fs APFS -format ULFO -ov "$DMG" >/dev/null
