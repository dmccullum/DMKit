#!/bin/zsh
# Copies Sparkle.framework into a SwiftPM-built app, adds the Frameworks rpath, and signs the framework
# inside-out the way Sparkle's docs ask: the XPC services, Autoupdate and Updater.app, then the framework.
# Run it after the app's own nested code is signed and before the app itself is signed.
#
#   ../DMKit/tools/embed-sparkle.sh App.app path/to/.build/<config> [identity]
#
# identity: "-" (the default) signs ad hoc; a Developer ID identity adds the hardened runtime and a timestamp.
set -euo pipefail

APP="${1:?usage: embed-sparkle.sh App.app build-dir [identity]}"
BUILD_DIR="${2:?usage: embed-sparkle.sh App.app build-dir [identity]}"
IDENTITY="${3:--}"
SRC="$BUILD_DIR/Sparkle.framework"
[[ -d "$SRC" ]] || { echo "No Sparkle.framework in $BUILD_DIR. Does the app link DMKit's DMUpdates?" >&2; exit 66; }

EXE="$APP/Contents/MacOS/$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$APP/Contents/Info.plist")"
FW="$APP/Contents/Frameworks/Sparkle.framework"
mkdir -p "$APP/Contents/Frameworks"
rm -rf "$FW"
/usr/bin/ditto "$SRC" "$FW"
/usr/bin/xattr -cr "$FW"

# SwiftPM links the executable against @rpath/Sparkle.framework but only adds @loader_path.
# Capture otool's output first: `| grep -q` can end the pipe early, and pipefail then fails the script.
LOADS="$(otool -l "$EXE")"
if [[ "$LOADS" != *"path @executable_path/../Frameworks "* ]]; then
    install_name_tool -add_rpath @executable_path/../Frameworks "$EXE"
fi

ARGS=(--force --sign "$IDENTITY")
[[ "$IDENTITY" == - ]] || ARGS+=(--options runtime --timestamp)
B="$FW/Versions/B"
codesign "${ARGS[@]}" "$B/XPCServices/Installer.xpc"
codesign "${ARGS[@]}" --preserve-metadata=entitlements "$B/XPCServices/Downloader.xpc"
codesign "${ARGS[@]}" "$B/Autoupdate"
codesign "${ARGS[@]}" "$B/Updater.app"
codesign "${ARGS[@]}" "$FW"
