#!/bin/zsh
# Builds the release DMG: the styled family window from tools/dmg/make-styled-dmg.sh.
#   make-dmg.sh App.app Out.dmg
# The accent comes from DMG_ACCENT, else from tools/dmg/accents.txt by bundle identifier,
# else graphite. Set DMG_PLAIN=1 for a plain DMG (app + Applications alias, no Finder layout).
set -euo pipefail
APP="${1:A}"; DMG="${2:A}"
HERE="${0:A:h}"
NAME="$(basename "$APP" .app)"

if [[ "${DMG_PLAIN:-0}" != 1 ]]; then
    if [[ -z "${DMG_ACCENT:-}" ]]; then
        ID="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP/Contents/Info.plist")"
        DMG_ACCENT="$(awk -v id="$ID" '$1 == id { print $2 }' "$HERE/dmg/accents.txt")"
    fi
    DMG_ACCENT="${DMG_ACCENT:-5E5E63}" exec "$HERE/dmg/make-styled-dmg.sh" "$APP" "$DMG"
fi

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
/usr/bin/ditto "$APP" "$STAGE/$NAME.app"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname "$NAME" -srcfolder "$STAGE" -fs APFS -format ULFO -ov "$DMG" >/dev/null
