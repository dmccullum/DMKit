#!/bin/zsh
# Builds a compressed DMG whose Finder window shows the app, an Applications alias, an
# Undertone gradient in the app's accent with a drag arrow, and the app icon as volume icon.
#   DMG_ACCENT=7C5CFF make-styled-dmg.sh App.app Out.dmg
# Same arguments as ../make-dmg.sh. DMG_ACCENT is hex without '#', default 5E5E63.
# Needs node (Undertone renderer), swift, and Automation access to Finder: the first run
# shows a prompt to let the calling app control Finder.
set -euo pipefail
APP="${1:A}"; DMG="${2:A}"
ACCENT="${DMG_ACCENT:-5E5E63}"; ACCENT="${ACCENT#\#}"
HERE="${0:A:h}"
NAME="$(basename "$APP" .app)"
WORK="$(mktemp -d)"
MNT=""
cleanup() {
  [[ -n "$MNT" && -d "$MNT" ]] && hdiutil detach "$MNT" -force >/dev/null 2>&1 || true
  rm -rf "$WORK"
}
trap cleanup EXIT

# 1. Background: gradient (2x) → arrow + label → 1x/2x PNGs → one multi-resolution TIFF.
python3 "$HERE/palette.py" "$ACCENT" > "$WORK/bg.undertone"
node "$HERE/undertone/render.js" --recipe "$WORK/bg.undertone" --size 1280x800 --out "$WORK/gradient.png" >/dev/null
swift "$HERE/decorate.swift" "$WORK/gradient.png" "$WORK/bg@2x.png" "$WORK/bg.png"
STAGE="$WORK/stage"
mkdir -p "$STAGE/.background"
tiffutil -cathidpicheck "$WORK/bg.png" "$WORK/bg@2x.png" -out "$STAGE/.background/background.tiff" >/dev/null 2>&1

# 2. Contents: app and Applications alias; find the app's .icns for the volume icon.
/usr/bin/ditto "$APP" "$STAGE/$NAME.app"
ln -s /Applications "$STAGE/Applications"
ICON="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIconFile' "$APP/Contents/Info.plist" 2>/dev/null || true)"
[[ -n "$ICON" && "$ICON" != *.icns ]] && ICON="$ICON.icns"

# 3. Read-write HFS+ image with room for Finder's .DS_Store.
SIZE_MB=$(( $(du -sm "$STAGE" | cut -f1) + 20 ))
hdiutil create -volname "$NAME" -srcfolder "$STAGE" -fs HFS+ -format UDRW -size "${SIZE_MB}m" -ov "$WORK/rw.dmg" >/dev/null
MNT="$(hdiutil attach "$WORK/rw.dmg" -readwrite -noverify -noautoopen | awk -F'\t' '/\/Volumes\//{print $NF}')"

# 4. Window layout. Content area is 640×400 points; icon positions are icon centers.
osascript - "$MNT" "$NAME.app" <<'APPLESCRIPT'
on run argv
  set mnt to item 1 of argv
  set appName to item 2 of argv
  tell application "Finder"
    set d to disk (name of (info for (POSIX file mnt as alias)))
    open d
    set w to container window of d
    set current view of w to icon view
    set toolbar visible of w to false
    set statusbar visible of w to false
    set pathbar visible of w to false
    set sidebar width of w to 0
    set bounds of w to {200, 120, 840, 548}
    set opts to icon view options of w
    set arrangement of opts to not arranged
    set icon size of opts to 128
    set text size of opts to 13
    set label position of opts to bottom
    set shows item info of opts to false
    set shows icon preview of opts to true
    set background picture of opts to file ".background:background.tiff" of d
    set position of item appName of d to {160, 190}
    set position of item "Applications" of d to {480, 190}
    update d without registering applications
    delay 1
    close w
    open d
    delay 1
    close container window of d
  end tell
end run
APPLESCRIPT

# Wait for Finder to write .DS_Store, then seal.
for _ in {1..20}; do [[ -f "$MNT/.DS_Store" ]] && break; sleep 0.5; done
[[ -f "$MNT/.DS_Store" ]] || { print -u2 "make-styled-dmg: Finder wrote no .DS_Store"; exit 1; }
# Volume icon goes in last: Finder deletes .VolumeIcon.icns while it lays out the window,
# and hdiutil -srcfolder leaves it out.
if [[ -n "$ICON" && -f "$APP/Contents/Resources/$ICON" ]]; then
  cp "$APP/Contents/Resources/$ICON" "$MNT/.VolumeIcon.icns"
  SetFile -a C "$MNT"
fi
chmod -Rf go-w "$MNT" 2>/dev/null || true
sync
hdiutil detach "$MNT" >/dev/null || { sleep 2; hdiutil detach "$MNT" -force >/dev/null; }
MNT=""
hdiutil convert "$WORK/rw.dmg" -format ULFO -ov -o "$DMG" >/dev/null
