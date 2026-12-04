# DMG window — brief

## Goal and audience
People who download one of the 8 family apps (Accent, Ditto, Glamshot, Granular, Pluck, Squish, Tally, Undertone) open the DMG, see one window, and drag the app to Applications.

## Deliverables and destination
- `DMKit/tools/dmg/make-styled-dmg.sh` (to replace `tools/make-dmg.sh`) builds a styled DMG for any family app: background image, icon positions, window size, volume icon.
- Background art per app, generated from the app's accent color, at 1x and 2x.
- Built headless from `release-app.sh`; no third-party installs (pip install was refused).

## Facts
- Accent colors: Accent violet #7C5CFF, Ditto blue, Glamshot system blue, Granular amber #E2A62B, Pluck petrol teal #0E7490, Squish orange, Tally green, Undertone graphite #5E5E63.
- Finder shows a DMG background as one static image: it doesn't switch for dark mode.
- On a background picture, Finder draws icon labels in black in both light and dark mode (checked on macOS 26, 2026-12-04).
- Finder deletes `.VolumeIcon.icns` while AppleScript lays out the window, and `hdiutil -srcfolder` leaves it out, so the script copies it in after the layout step.
- Undertone renders the family's Organic gradient + film grain (`undertone-backgrounds` skill matches the app pixel for pixel).

## What to match
- The family's About windows and icons (DMKit/FAMILY.md, memory: app-icon-direction).

## Good means (approved 2026-12-04)
1. The app icon and the Applications folder are the only two things the eye lands on; the drag direction is obvious without reading.
2. Each app's DMG is recognizably that app (its accent color), and all 8 look like one family.
3. Text is legible in Finder's light and dark mode, since the background can't switch.
4. Sharp on Retina (2x art), no blur or JPEG artifacts.
5. Volume icon in the Finder sidebar/desktop is the app's own icon.

## Decisions
- 2026-12-04: Background = Undertone Organic gradient + grain in each app's accent color. Drag cue = arrow + short label ("Drag to Applications"). Volume icon = app icon (good-means 5). No name/version text and no Read Me in the window (extras question skipped, so not added).
- 2026-12-04: Distribution is Developer ID DMG now, App Store later. DMG tool lives in DMKit/tools, called by each app's `scripts/release.sh`.
- 2026-12-04: Window 640×400 pt content, 128 pt icons, app at (160,190), Applications at (480,190), 13 pt labels. Arrow 2.5 pt white curve x 254→384; "Drag to Applications" 13 pt semibold white at 92%, under the arrow. Gradient: label bands OKLab L 0.63 (black labels 4.6–6.8:1), middle L 0.49. Background as a 1x+2x TIFF.
- 2026-12-04: A soft dark shade under the arrow and label was tried for white-text contrast; Daniel preferred it without. White label measures 4.0–4.5:1.
- 2026-12-04: Daniel reviews this himself; no reviewer subagent for this piece.

## Status
- 2026-12-04: Plain DMG (app + Applications alias) works.
- 2026-12-04: Styled DMGs built for all 8 apps and checked in Finder, light and dark; Daniel approved the look. Not checked: the 2x art on a Retina display (this Mac's display captured at 1x; the TIFF holds both reps). Waiting for the parent session to swap `make-styled-dmg.sh` into `release-app.sh`.
