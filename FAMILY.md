# Family rules

The written standard for Accent, Ditto, Glamshot, Granular, Pluck, Squish, Tally and Undertone, and for any agent working on them. Each rule is one decision. Cite rules by ID in commits and app AGENTS.md files. Where DMKit implements a rule, the component is named; use it instead of a local copy.

Targets: macOS 26 Tahoe minimum, built with Xcode 27 and the macOS 27 SDK, so every app must look right on both 26 and 27.

## Rules

**F1 Build baseline.** macOS 26.0 deployment target. Swift 6 language mode. MainActor default isolation: `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` and `SWIFT_APPROACHABLE_CONCURRENCY = YES` in Xcode projects, `.defaultIsolation(MainActor.self)` in SwiftPM app targets (tools 6.2). `@Observable` only, no `ObservableObject`. Delete pre-26 code: `#available(macOS 26, *)` else-branches, `.regularMaterial` stand-ins for glass, no-op helpers. Keep `#available(macOS 27, *)` gates for 27-only API.

**F2 Info.plist identity.** `NSHumanReadableCopyright` is “Copyright © 2026 Daniel McCullum. Licensed under <license>.” using the repo's LICENSE (GPL-3.0 or MIT); with no LICENSE file, leave it and ask. Every app sets `LSApplicationCategoryType`. Bundle ids sit under `com.danielmccullum` (`com.danielmccullum.Accent`, `.ditto`, `.Glamshot`, `.Granular`, `.Pluck`, `.Squish`, `.Tally`, `.Undertone`). Exported document types keep their existing identifiers (Accent's `studio.accent.project`) because saved files depend on them. A changed id needs a one-time UserDefaults migration from the old domain.

**F3 Icons.** One Icon Composer `.icon` file per app with explicit dark and tinted fills, checked in clear mode. No watchOS `circles` platform entry.

**F4 Accent color.** Each app ships an `AccentColor` asset (light and dark) and sets `NSAccentColorName`. Chrome uses `Color.accentColor` / `NSColor.controlAccentColor` only, so the user's system accent wins when they pick one. Never read `Color("AccentColor")` for chrome. Brand colors stay free in content and illustration.

| App | Accent |
|---|---|
| Accent | violet #7C5CFF |
| Ditto | blue, #2F6FE0 light / #669EFF dark |
| Glamshot | system blue, #007AFF light / #0A84FF dark (shares Ditto’s hue, by choice) |
| Granular | film amber, #A86A00 light / #E2A62B dark |
| Pluck | petrol (#0E7490 light, #1EA1BC dark) |
| Squish | orange (existing asset) |
| Tally | green, #23855A light / #3CC488 dark |
| Undertone | graphite, #5E5E63 light / #6C6C70 dark |

**F5 Appearance follows the system.** Accent alone forces Dark Aqua, like Final Cut Pro. Elsewhere a dark media stage is content, not a forced appearance.

**F6 Scene modifiers, not NSWindow surgery.** Use `.windowStyle`, `.windowResizability`, `.windowBackgroundDragBehavior`, `.restorationBehavior`, `.defaultPosition`, `.containerBackground(for: .window)`, `.toolbarBackgroundVisibility`, `.windowMinimizeBehavior`. No reaching into the title bar's view hierarchy. Turn window tabbing off where tabs mean nothing. Every window keeps a visible, draggable chrome band, or, when the title bar is hidden, uses `.windowBackgroundDragBehavior(.enabled)` or a `WindowDragGesture` on a layer behind the content (as `AboutScene` does, so its signature keeps its own drags). Allowed exceptions, each needed for behavior SwiftUI has no modifier for: Pluck's `WindowAspectConfigurator` (window keeps the video's aspect), Undertone's `UndertoneAppDelegate.style(_:)`, and Accent's `hideDocumentOpenItems()` (hides AppKit's duplicate Open items).

**F7 About window.** `AboutScene`, opened by `AboutCommands()` in the main scene's `.commands`. Top to bottom: icon with no added shadow, name, one interactive signature moment that belongs to the app, “Version x (build)”, the copyright line, then Website, Source Code and Acknowledgements. When the signature is the icon art itself (Ditto, Squish), `showsIcon: false` drops the icon and the signature takes its place. There is no maker line; Accent's caption reel says “Made with love by Daniel McCullum” as part of its signature. The signature is either obviously interactive (drag, scrub, click) or follows the pointer on its own; it does nothing until touched or hovered, except that a signature whose interaction isn't obvious may invite it (Squish's clamp floats gently up and down until grabbed, only while the window is key), and it honors Reduce Motion. An app may fill the window with one `backdrop` that belongs to it (Granular's camera metal, Undertone's live gradient), keeping the text legible on it. No taglines, no stacked materials, no blur blobs.

**F8 Settings.** Every app has a `Settings` scene. Panes are `Form` with `.formStyle(.grouped)`, `DMLayout.settingsWidth` (500) wide, sized to their content. Tabs (`Tab("…", systemImage:)`) only with two or more panes. Changes apply at once: no Apply or Reset buttons. Use the system's words (“Open at Login”). Links such as “Edit Presets…” open Settings on the right tab.

**F9 Everything is in the menu bar.** Every user action has a menu item, routed with `@FocusedValue` and `.focusedSceneValue` (or `.focusedValue` when it should act only while a specific view has focus). Items are disabled, never hidden. Titles name their target where it helps (“Eject “A-Cam A004””). Toolbar buttons, context menus and in-window controls repeat menu commands; none is the only path.

**F10 File panels are sheets.** `NSSavePanel.present(in:)`, `beginSheetModal(for:)`, `.fileImporter` or `.fileExporter`. `runModal()` only when no window exists. Alerts that are not tied to one window, such as a quit confirmation, may use `NSAlert.runModal()`.

**F11 Undo, not confirmation.** Name every undo step (`UndoCommands` shows the names). Coalesce a continuous gesture into one step. Destructive actions are undoable. Confirm only what undo can't restore, and name the action on the button (“Delete 12 Photos”).

**F12 Status, not toasts.** `StatusCapsule`: at least 4 s, or until the next status when it carries a button; pauses on hover; announced to VoiceOver. Never carries errors: errors are alerts titled with what failed (“Couldn’t Export Image”). Long work with progress and Cancel goes in a persistent activity area, as in Accent's toolbar.

**F13 Liquid Glass.** See [Glass](#glass).

**F14 Accessibility trio.** See [Accessibility](#accessibility).

**F15 System integration.** Every app has App Intents with an `AppShortcutsProvider` for its core verb, Share for its output, drag-out of its output as a named file, paste-in where input is a file or text, a Dock menu with its one or two most-used commands, and exported `UTType`s for any file it writes.

**F16 Release pipeline.** One shared script compiles the `.icon` with `actool`, signs with Developer ID and `--options runtime` (not `--deep`), notarizes and staples, and appends to a Sparkle 2 appcast. Add “Check for Updates…” to the app menu once Sparkle is in.

## Shortcut map

One meaning per shortcut across all eight apps. Never reassign a standard macOS shortcut. Each app follows the closest Apple precedent for its noun: an app that copies a Style uses ⌥⌘C / ⌥⌘V, and one that copies Settings or Edits uses ⇧⌘C / ⇧⌘V.

| Keys | Meaning |
|---|---|
| ⌘O | Open or import the app's primary input; works with no window open |
| ⌘S | Save the document or current output (“Save Frame…” when it opens a panel) |
| ⌘E / ⇧⌘E | Export primary output / secondary export |
| ⌘C | Copy the selection, or the output image when nothing textual is selected (replace the pasteboard group; never a second ⌘C item) |
| ⌥⌘C / ⌥⌘V | Copy / Paste Style (Pages, Keynote and TextEdit) |
| ⇧⌘C / ⇧⌘V | Copy / Paste Settings or Edits (Photos) |
| ⇧⌘R | Show in Finder |
| ⌘. | Cancel long work |
| Space / ⌘Y | Quick Look the selection (Play/Pause in video apps) |
| ⌘I | Get Info (Accent: Import, as in Final Cut Pro) |
| ⌥⌘I | Show/Hide Inspector |
| ⌃⌘S | Show/Hide Sidebar |
| ⌘= / ⌘- / ⌘0 | Zoom In / Zoom Out / Actual Size or Fit |
| ⌘? | <App> Help |
| ⌥⌘1… | Pick a style or recipe by position |

Video transport, identical in Accent and Pluck: Space Play/Pause (one item titled “Play/Pause”); J K L Play Backward / Pause / Play Forward, repeat to double speed, hold K with J or L to step a frame; ← → Previous / Next Frame; ⇧← ⇧→ jump back / forward 10 frames, as in Final Cut Pro; ↑ ↓ Previous / Next caption or edit; Home / End Go to Beginning / Go to End. Match keys by character, not key code.

## Menus

**Skeleton.**

- App: About · — · Settings… ⌘, · — · Services · — · Hide / Quit.
- File: New / Open… / Open Recent ▸ · — · Close ⌘W / Save · — · Export / Share ▸ · — · Show in Finder. Add items with `CommandGroup(after:)`; replacing `.saveItem` also removes Close.
- Edit: Undo / Redo with names · the pasteboard group wired to the app's content · Find only when there is something to find.
- View: sidebar, inspector, zoom, display options.
- App menus (Captions, Recipe, Gradient, Transfer, Snippet): the nouns the app works on.
- Window: the system list; no hand-made duplicates.
- Help, identical in all eight (`FamilyHelpCommands`): <App> Help ⌘? opens a hosted guide page, then Keyboard Shortcuts, Release Notes, Report an Issue…, then Acknowledgements.

**Context-menu order.** Separators between groups:

1. Primary action (Open; Copy for Ditto; Use Recipe; Start)
2. Open With ▸ / Show in Finder / Quick Look
3. Get Info / Edit… / Rename / Duplicate
4. Copy / Copy Link / Share ▸
5. App-specific actions
6. The destructive action, alone after a separator

Every canvas or main object has a context menu that repeats Copy, Share and Export. In the video apps, Copy and Share act on the current frame as an image, and Export is the app's main export (Accent's Export Captioned Video…, Pluck's Save Frame…). An app that writes its output as it works (Squish) has no Export item; its result rows offer Copy and Share on the written file. Context menus repeat menu-bar commands; they are never the only path.

**Menu icons.** No SF Symbols on menu-bar items, context-menu items, or in-window pop-up and pull-down `Menu`s. macOS 27 hides them by default, and John Gruber's position, which this family follows, is that Tahoe's menu icons were a mistake; leaving them in makes 26 and 27 look different. Write plain `Button("Title")`. Keep the images macOS adds itself (Share, Settings, Print) and images that are the content: file and app icons in Open With and recents, color swatches, recipe and canister thumbnails. Toolbar buttons keep their symbols, written as `Label(title, systemImage:)` so VoiceOver and Icon and Text mode get a title.

**Inspector cards.** `InspectorCard` throughout. Each card's header has an SF Symbol in the accent color, the same symbol for the same idea across apps (`aqi.medium` for grain, `textformat` for font). One color only, never a color per card. A card with an on/off switch passes `isActive`: off, its symbol and title turn gray and its fill goes, leaving the outline. In-window symbols are not menu icons; the menu rule below doesn't apply to them.

**Window titles.** File name as title, facts as subtitle joined by “ · ” (“1080×1920 · 23.976 fps”). A proxy icon via `navigationDocument` where a file is open.

## Glass

- Glass on everything that floats over content: controls (`FloatingBar`, `StatusCapsule`) and floating panels, such as an inspector or tool pane over a canvas, as in Pixelmator Pro (`.floatingGlass(in:)`). Docked chrome stays flat: a sidebar or inspector that is its own column, and empty-state buttons; empty-state primary buttons are `.borderedProminent`.
- No glass button inside a glass shape. Siblings go in one `GlassEffectContainer`.
- `.interactive()` on buttons only, never on a container holding a slider or scrubber.
- No shadows or hairline strokes on top of glass.
- Nested shapes are concentric: `ConcentricRectangle`, `.containerShape`, or `DMRadius.inner(outer:padding:)`.
- No material where glass belongs, and no glass inside the system's glass sidebar.
- A window may tint itself from its content at low opacity, never under the toolbar band, and not under Reduce Transparency.
- Test custom glass tints at both ends of macOS 27's transparency slider.

## Accessibility

- **Reduce Motion** replaces moves, scales and springs with fades, including `NSWindow` frame animations (`NSWorkspace.shared.accessibilityDisplayShouldReduceMotion`). `DMMotion` does this for its curves.
- **Reduce Transparency** replaces custom tints, backdrops and materials with opaque fills. `.floatingGlass(in:)` does this for glass; over a dark media stage use `.floatingGlassFallback(.darkStage)`, so the fill stays dark.
- **Increase Contrast** (`@Environment(\.colorSchemeContrast) == .increased`) raises low-opacity hairlines, strokes and secondary text. `DMStroke` and `.dmHairline(_:)` do this for hairlines.
- Icon-only buttons are `Label(…).labelStyle(.iconOnly)` with `.help(…)`, so VoiceOver reads a name and the pointer shows a tooltip.
- Custom controls expose a role, a value and adjustable actions (`InspectorSlider` is the model).
- Hover changes tint or stroke, never scale; scale is for drag lift only. Springs stay at `DMMotion` values: no damping below about 0.7 outside a deliberate moment.

## Type

Text styles, not fixed point sizes, except in art and drawn displays. `.monospacedDigit()` on every changing number. SF Rounded only for hero numerals.

## Copy

- Say what happens. No taglines and no characterizing adjectives.
- Title case for menu items, buttons and pop-up items.
- Curly quotes and apostrophes (“ ” ’), and “…” on items that ask for more input before acting.
- A button's label matches the menu item it mirrors, word for word.
- Alerts are titled with what failed (“Couldn’t Export Image”); the message says why and what to do.
- Drop states read “Drop <things> to <verb>” (“Drop images to squish”), and “Let go to <verb>” while a drag hovers (“Let go to squish”), with one button titled like the File menu item (“Open Video…”), and the `DropTarget` outline on hover.
- Shortcut tooltips list modifiers in Apple's order: ⌃ ⌥ ⇧ ⌘ (“⇧⌘N”).
