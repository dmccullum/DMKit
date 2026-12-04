#!/bin/zsh
# Notarizes a Developer ID–signed .app and wraps it in a signed, notarized, stapled DMG.
#
#   ../DMKit/tools/release-app.sh path/to/App.app [output-dir]
#
# Needs: the app already signed with "Developer ID Application" and the hardened runtime,
# and a notarytool keychain profile named "notary" (override with NOTARY_PROFILE).
# Writes <output-dir>/<App>-<CFBundleShortVersionString>.dmg (output-dir defaults to the app's folder).
set -euo pipefail

APP="${1:?usage: release-app.sh App.app [output-dir]}"
APP="${APP:A}"
OUT="${2:-${APP:h}}"
PROFILE="${NOTARY_PROFILE:-notary}"
TOOLS="${0:A:h}"

NAME="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleName' "$APP/Contents/Info.plist" 2>/dev/null || basename "$APP" .app)"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Contents/Info.plist")"
DMG="$OUT/$NAME-$VERSION.dmg"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

step() { print -P "%B==> $1%b" }

step "Checking $NAME $VERSION's signature"
codesign --verify --deep --strict "$APP"
# Read codesign's report once and parse it in zsh: piping it into `awk … exit` or `grep -q`
# closes the pipe early, and under pipefail codesign's SIGPIPE (141) ends the script.
SIGINFO="$(codesign -dvv "$APP" 2>&1)"
AUTHORITY=""
for line in "${(@f)SIGINFO}"; do
    if [[ -z "$AUTHORITY" && "$line" == Authority=* ]]; then AUTHORITY="${line#Authority=}"; fi
done
[[ "$AUTHORITY" == "Developer ID Application:"* ]] || { echo "Signed by '$AUTHORITY', not Developer ID." >&2; exit 65; }
[[ "$SIGINFO" == *flags=*runtime* ]] || { echo "Hardened runtime is off." >&2; exit 65; }
IDENTITY="$AUTHORITY"

step "Notarizing the app"
/usr/bin/ditto -c -k --keepParent "$APP" "$WORK/$NAME.zip"
xcrun notarytool submit "$WORK/$NAME.zip" --keychain-profile "$PROFILE" --wait
xcrun stapler staple "$APP"

step "Building $DMG"
mkdir -p "$OUT"
rm -f "$DMG"
"$TOOLS/make-dmg.sh" "$APP" "$DMG"
codesign --force --timestamp --sign "$IDENTITY" "$DMG"

step "Notarizing the DMG"
xcrun notarytool submit "$DMG" --keychain-profile "$PROFILE" --wait
xcrun stapler staple "$DMG"

step "Gatekeeper check"
spctl --assess --type open --context context:primary-signature -v "$DMG"
spctl --assess --type execute -v "$APP"
print -r -- "$DMG"
