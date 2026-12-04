#!/bin/zsh
# Notarizes a Developer ID–signed .app and wraps it in a signed, notarized, stapled DMG.
#
#   ../DMKit/tools/release-app.sh path/to/App.app [output-dir]
#
# Needs: the app already signed with "Developer ID Application" and the hardened runtime,
# and a notarytool keychain profile named "notary" (override with NOTARY_PROFILE).
# Writes <output-dir>/<App>-<CFBundleShortVersionString>.dmg (output-dir defaults to the app's folder).
#
# Apps whose Info.plist has SUFeedURL are also published for Sparkle: the DMG is signed with the EdDSA key
# in the login keychain (sign_update), an <item> with the `## <version>` section of the repo's
# RELEASE_NOTES.md is added to the live appcast, and the DMG and appcast are uploaded to the R2 bucket
# behind the feed (danielm-apps on apps.danielm.cc), plus a copy as <slug>/latest.dmg. PUBLISH=0 builds the DMG without publishing.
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

FEED="$(/usr/libexec/PlistBuddy -c 'Print :SUFeedURL' "$APP/Contents/Info.plist" 2>/dev/null || true)"
PUBLISH="${PUBLISH:-1}"
[[ -n "$FEED" ]] || PUBLISH=0
if (( PUBLISH )); then
    step "Checking the Sparkle setup"
    plist() { /usr/libexec/PlistBuddy -c "Print :$1" "$APP/Contents/Info.plist" }
    BUILD="$(plist CFBundleVersion)"
    MIN_OS="$(plist LSMinimumSystemVersion 2>/dev/null || echo 26.0)"
    [[ "$BUILD" == <-> ]] || { echo "CFBundleVersion '$BUILD' isn't a whole number; Sparkle compares it." >&2; exit 65; }
    [[ -d "$APP/Contents/Frameworks/Sparkle.framework" ]] || { echo "Sparkle.framework isn't in the app." >&2; exit 65; }
    SPARKLE_BIN="${SPARKLE_BIN:-$TOOLS/../.build/artifacts/sparkle/Sparkle/bin}"
    if [[ ! -x "$SPARKLE_BIN/sign_update" ]]; then
        swift build --package-path "$TOOLS/.." --target DMUpdates > /dev/null
    fi
    [[ "$(plist SUPublicEDKey)" == "$("$SPARKLE_BIN/generate_keys" -p)" ]] \
        || { echo "SUPublicEDKey doesn't match the EdDSA key in the login keychain." >&2; exit 65; }
    REPO="$(git -C "$OUT" rev-parse --show-toplevel 2>/dev/null || git -C "${APP:h}" rev-parse --show-toplevel)"
    NOTES="${RELEASE_NOTES:-$REPO/RELEASE_NOTES.md}"
    [[ -f "$NOTES" ]] && grep -Eq "^## +$VERSION( |\$)" "$NOTES" \
        || { echo "Add a “## $VERSION” section to $NOTES." >&2; exit 65; }
    # https://apps.danielm.cc/<slug>/appcast.xml → objects <slug>/… in the bucket.
    FEED_DIR="${FEED%/*}"
    SLUG="${FEED_DIR##*/}"
    BUCKET="${R2_BUCKET:-danielm-apps}"
    export CLOUDFLARE_ACCOUNT_ID="${CLOUDFLARE_ACCOUNT_ID:-e5d7ab72e31340bd1a88e2a605d5f6a5}"
    WRANGLER="${WRANGLER:-$(command -v wrangler || print -r -- "$TOOLS/../../website/node_modules/.bin/wrangler")}"
    [[ -x "$WRANGLER" ]] || { echo "No wrangler. Set WRANGLER, or run pnpm install in ../website." >&2; exit 69; }
fi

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

if (( PUBLISH )); then
    step "Publishing $NAME $VERSION ($BUILD) to $FEED"
    SIG="$("$SPARKLE_BIN/sign_update" "$DMG")"
    [[ "$SIG" =~ 'sparkle:edSignature="([^"]+)" length="([0-9]+)"' ]] || { echo "sign_update printed: $SIG" >&2; exit 70; }
    ED_SIG="$match[1]" LENGTH="$match[2]"
    DMG_NAME="${DMG:t}"
    python3 "$TOOLS/appcast.py" --feed-url "$FEED" --title "$NAME" --version "$VERSION" --build "$BUILD" \
        --min-os "$MIN_OS" --dmg-url "$FEED_DIR/$DMG_NAME" --length "$LENGTH" --signature "$ED_SIG" \
        --notes "$NOTES" --out "$WORK/appcast.xml"
    cp "$WORK/appcast.xml" "$OUT/appcast.xml"
    "$WRANGLER" r2 object put "$BUCKET/$SLUG/$DMG_NAME" --remote --file "$DMG" \
        --content-type application/x-apple-diskimage --cache-control "public, max-age=31536000, immutable"
    # latest.dmg always serves the newest release, saved under its versioned name.
    "$WRANGLER" r2 object put "$BUCKET/$SLUG/latest.dmg" --remote --file "$DMG" \
        --content-type application/x-apple-diskimage --cache-control "no-cache" \
        --content-disposition "attachment; filename=\"$DMG_NAME\""
    "$WRANGLER" r2 object put "$BUCKET/$SLUG/appcast.xml" --remote --file "$WORK/appcast.xml" \
        --content-type "application/xml; charset=utf-8" --cache-control "no-cache"
    print -r -- "Published $FEED"
fi
# Keep one folder with every app's newest DMG: older versions of this app move to Older/.
# DMG_ARCHIVE= (empty) turns this off.
ARCHIVE="${DMG_ARCHIVE-$HOME/Documents/DMGs}"
if [[ -n "$ARCHIVE" ]]; then
    mkdir -p "$ARCHIVE/Older"
    for old in "$ARCHIVE/$NAME-"*.dmg(N); do [[ "$old" == "$ARCHIVE/${DMG:t}" ]] || mv -f "$old" "$ARCHIVE/Older/"; done
    cp -p "$DMG" "$ARCHIVE/"
fi
print -r -- "$DMG"
