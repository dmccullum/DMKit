# DMKit

DMKit is the Swift package shared by the eight Mac apps (Accent, Ditto, Glamshot, Granular, Pluck, Squish, Tally and Undertone). It holds the About window, the Help menu, Undo titles, the status capsule, the inspector controls, the floating control bar, the drop outline, file panels as sheets, Dock progress, Open Recent and the shared tokens. Each component is lifted from the app that already did it best, so adopting one replaces that app's own copy.

The written rules the components implement are in [FAMILY.md](FAMILY.md). Agents adopting DMKit in an app follow [AGENTS.md](AGENTS.md). The web counterpart is the DM Design Language folder; DMKit doesn't share code with it.

## Requirements

- macOS 26.0 or later, Xcode 27 (Swift tools 6.2).
- Swift 6 language mode. The library is built with `.defaultIsolation(MainActor.self)`, so its views, commands and stores are main-actor types. Pure value types (`AppInfo`, `SliderValueFormat`, `DockProgressThrottle`, `RecentItem`, `DMRadius`, `DMLayout`, `DMStroke`, `FloatingGlassFallback`) are `nonisolated`.
- `DMKit` has no dependencies. `DMUpdates` depends on Sparkle 2.

## Adding DMKit to an app

Apps fetch DMKit from GitHub by version, so a fresh clone of any app builds with no other setup. Each app's `Package.resolved` records the exact DMKit commit it builds against.

**SwiftPM apps** (Accent, Glamshot, Granular, Tally, Undertone). In `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/dmccullum/DMKit.git", from: "1.0.0")
],
targets: [
    .executableTarget(name: "Granular", dependencies: [
        .product(name: "DMKit", package: "DMKit")
    ])
]
```

**Xcode projects** (Ditto, Pluck, Squish). File › Add Package Dependencies…, paste `https://github.com/dmccullum/DMKit.git`, choose Up to Next Major Version from 1.0.0, then add the `DMKit` library to the app target.

## Updates (DMUpdates)

`DMUpdates` is a second library for the Developer ID builds; App Store builds link `DMKit` only. Add `.product(name: "DMUpdates", package: "DMKit")` to the app target (in Xcode, link `DMUpdates` too), `import DMUpdates`, and put `UpdateCommands()` after `AboutCommands()` in the main scene's `.commands`. That adds Check for Updates… after About <App> and starts Sparkle at launch.

The app's Info.plist sets `SUFeedURL` (`https://apps.danielm.cc/<app>/appcast.xml`), `SUPublicEDKey`, `SUEnableAutomaticChecks` YES, `SUScheduledCheckInterval` 86400, `SUAllowsAutomaticUpdates` YES and `SUAutomaticallyUpdate` NO. Sandboxed apps add `SUEnableInstallerLauncherService` and `SUEnableDownloaderService` YES, and the `com.apple.security.temporary-exception.mach-lookup.global-name` entitlement with `<bundle id>-spks` and `<bundle id>-spki`.

SwiftPM apps copy and sign the framework with `tools/embed-sparkle.sh App.app .build/<config> "$SIGN_IDENTITY"`, after their own nested code and before the app. Xcode embeds and signs it. `tools/release-app.sh` publishes any app with `SUFeedURL`: it signs the DMG with the EdDSA key in the login keychain, adds the `## <version>` section of the repo's `RELEASE_NOTES.md` to the appcast, and uploads both to the `danielm-apps` R2 bucket.

## Changing DMKit

To try a DMKit change in an app before releasing it, point the app at your local checkout:

- **SwiftPM apps:** run `swift package edit DMKit --path ../DMKit` in the app's folder. The app builds against `../DMKit` until you run `swift package unedit DMKit`.
- **Xcode projects:** drag the `DMKit` folder into the project navigator. A local package with the same name overrides the GitHub one until you remove that reference.

To release it, commit and push DMKit, tag the commit (`1.0.1` for fixes, `1.1.0` for additions, `2.0.0` for changes that break an app), push the tag, then update each app: `swift package update DMKit` for SwiftPM apps, File › Packages › Update to Latest Package Versions in Xcode. Commit the changed `Package.resolved` in each app.

Then `import DMKit` in the files that use it.

## Components

### AboutScene

A `Window` scene for App › About: hidden title bar, dragged by anything but the signature, sized to its content, centered, not restored at launch, never minimized, and kept out of the Window menu. It shows the app icon (no added shadow), the name, the app's signature view, “Version x (build)” from Info.plist, the `NSHumanReadableCopyright` text with one line per sentence (“Copyright © 2026 Daniel McCullum.” over “Licensed under GPL-3.0.”), and Website, Source Code and Acknowledgements link buttons for whichever URLs you pass. `AboutView` is the same layout without the window, and `AppInfo` reads the name, version, build and copyright. The name is the first present of `CFBundleDisplayName`, `CFBundleName` (each localized first), the `.app` folder's name and the process name. Pass `showsIcon: false` when the signature is the icon art itself, as Ditto's mark and Squish's clamp are; the icon is hidden and the signature sits in its place above the name. An unbundled `swift run` build has no Info.plist and would show its executable's name (“TallyApp”), so `AboutScene`, `AboutCommands` and `FamilyHelpCommands` each take `appName:`, and `AppInfo.named(_:)` swaps the name in an `AppInfo`.

Pass `backdrop:` (an `AnyView`) to fill the window behind the content, such as Granular's camera metal; it never takes clicks, so the window still drags from it. `AboutView` puts the pointer's location over the window, or nil when it's outside, in the environment as `aboutPointerLocation`, measured in the named space `AboutView.pointerSpace`, so a backdrop or signature can follow the pointer without hit-testing.

The signature keeps every drag that starts on it, so a dial or clamp never moves the window. `AboutScene` turns off `.windowBackgroundDragBehavior` and `AboutView` puts a `WindowDragGesture` on a layer behind its content instead. The icon, name, maker and copyright lines let presses through to that layer; the signature's whole frame takes them, so a press there never reaches it, whether the signature uses SwiftUI gestures or an AppKit view. The version line stays selectable and the link buttons stay buttons.

`AboutScene` doesn't add the menu item. Add `AboutCommands()` to the main scene's `.commands`; it replaces App › About with “About <App>”, which opens the About window. `AboutScene` removes its own scene's commands so it stays out of the Window menu, and commands attached to that scene would depend on how SwiftUI treats `.commands` after `.commandsRemoved()`, which its documentation doesn't say.

```swift
WindowGroup { ContentView() }
    .commands {
        AboutCommands()
        // or, for a build whose executable name isn't the app's name:
        // AboutCommands(appName: "Tally")
    }

AboutScene(links: AboutLinks(
    website: URL(string: "https://example.com/pluck"),
    sourceCode: URL(string: "https://example.com/pluck/source"),
    acknowledgements: Bundle.main.url(forResource: "THIRD_PARTY_NOTICES", withExtension: "txt")
)) {
    FilmToPhotoCapsule()
}
```

### FamilyHelpCommands

Replaces the Help menu with “<App> Help” ⌘?, then “Keyboard Shortcuts”, “Release Notes” and “Report an Issue…”, then “Acknowledgements”. Each item after the first appears only when you give it a target. “<App> Help” and Keyboard Shortcuts take a `Target`: `.url(_:)`, or `.action(_:)` to open an in-app window. `help:` also takes a plain `URL`. URLs open with `NSWorkspace`, so a bundled text file opens in the user's text viewer.

```swift
.commands {
    FamilyHelpCommands(
        help: URL(string: "https://example.com/granular/help")!,
        keyboardShortcuts: .url(URL(string: "https://example.com/granular/help#shortcuts")!),
        reportIssue: URL(string: "https://example.com/granular/issues/new"),
        acknowledgements: Bundle.main.url(forResource: "THIRD_PARTY_NOTICES", withExtension: "txt")
    )
}
```

An app whose guide is its own window passes actions, from a `Commands` type that reads `@Environment(\.openWindow)`:

```swift
FamilyHelpCommands(
    help: .action { openWindow(id: "help") },
    keyboardShortcuts: .action { showHelp(at: .shortcuts) },
    reportIssue: URL(string: "https://example.com/ditto/issues/new")
)
```

### UndoCommands

Replaces Edit › Undo and Redo with items titled from the key window's undo manager (“Undo Change Drive Color”), disabled when there's nothing to undo or redo. Name each step with `undoManager.setActionName(_:)`.

```swift
.commands { UndoCommands() }
```

### StatusCapsule

`.statusCapsule($status)` shows a `StatusMessage` in a glass capsule over the view, at the bottom by default. A plain message stays at least 4 seconds, longer for long text, and its countdown stops while the pointer is over it. A message with a button stays until the next status replaces it or the button is used. `StatusMessage.progress(_:cancel:)` shows a spinner with the text until you clear or replace it. `leading:` puts an `.image(Image)` (a symbol at the text's size) or a `.thumbnail(NSImage)` before the text; a thumbnail is fitted into 40 × 24 points with 4-point rounded corners. An `Action`'s `help:` is the button's tooltip. Each new status is posted to VoiceOver as an announcement. The capsule slides in, or fades under Reduce Motion, and is an opaque capsule under Reduce Transparency. The button inside is a plain borderless button, not glass.

Errors are never statuses. Show an alert titled with what failed (“Couldn’t Export Image”), with the reason in its message. Long-running work that needs a Cancel button and live progress belongs in a persistent activity area, as in Accent's toolbar (`ShellActivityView.swift`).

```swift
@State private var status: StatusMessage?

canvas
    .statusCapsule($status)

status = .progress("Rendering full-size image")
status = StatusMessage("Exported “Dusk.png”", action: .init("Show in Finder") { reveal(url) })
status = StatusMessage("Saved “Frame 0412.png”", leading: .thumbnail(frameImage),
                       action: .init("Show in Finder", help: "⇧⌘R") { reveal(url) })
```

### Inspector controls

`InspectorCard` groups controls under a semibold title with a trailing slot for a `CardResetButton` or a switch, on a 4.5% fill with a hairline that rises under Increase Contrast. `systemImage:` puts an accent-colored SF Symbol before the title at the title's size and weight, in a 20-point column; a symbol wider than 18 points is scaled down to fit. `isActive: false` marks a switched-off card: the symbol and title turn secondary and the fill goes, leaving the hairline. `InspectorSlider` puts the title and value on one line over a full-width slider. It calls `preview` while dragging and `commit` once on release, so the app registers one undo step per gesture. With the initializer whose closures take an `InspectorSlider.Change` (`.drag`, `.nudge`, `.typed`, `.adjust` for VoiceOver, `.reset`), each preview and commit also says what made the change, and `change.undoActionName(for: "Exposure")` returns “Reset Exposure” or “Change Exposure”. Double-click the title or the slider to restore the default, which a tick marks under the track. Click the value to type one: Return commits, Esc cancels, anything that isn't a number beeps, and the result is clamped to the range. With the slider focused, ← and → nudge one step and ⇧ ten; a run of nudges commits once. VoiceOver can adjust it and has a Reset to Default action. `SliderValueFormat` sets the scale, sign, unit, decimals and step. `FilledSegments` is an `NSSegmentedControl` whose segments split the full width, and `StackedControl` puts a title over a control. Use `DMLayout.inspectorPadding` and `DMLayout.inspectorSpacing` around the cards.

```swift
InspectorCard("Exposure") {
    CardResetButton("Reset Exposure") { model.resetExposure() }
} content: {
    InspectorSlider("Exposure", value: draft.exposure, in: -2...2, default: 0,
                    format: SliderValueFormat(fractionDigits: 1, isSigned: true, unit: .stops, step: 0.1),
                    preview: { draft.exposure = $0 },
                    commit: { model.commit(draft, as: "Change Exposure") })
    InspectorSlider("Grain", value: draft.grain, in: 0...1, default: 0.5) { value, _ in
        draft.grain = value
    } commit: { change in
        model.commit(draft, as: change.undoActionName(for: "Grain"))
    }
    FilledSegments("Look", selection: $look, segments: [
        .init(value: .natural, title: "Natural"), .init(value: .film, title: "Film")
    ])
}
```

### FloatingBar

A glass capsule for controls over content: a transport, a zoom bar, a color tray. `shape:` takes any `InsettableShape` in place of the capsule, and `axis: .vertical` stacks the content for several rows or a grid. `padding:` overrides the inner padding: 6 points above and below and 10 at the ends in a row, 10 on every side in a stack. Regular control size, fixed inner padding, no shadow or stroke, and never `.interactive()`, so a slider inside doesn't make the bar flex. Buttons inside use `.buttonStyle(.floatingBar)` (no glass; a fill on hover and press). Standalone glass buttons that sit beside the bar go in `accessory` with `.buttonStyle(.glass)`; the bar and its accessories share one `GlassEffectContainer`. Under Reduce Transparency the bar is an opaque shape with a hairline. `.floatingGlass(in:tint:fallback:)` applies the same glass and fallback to any other floating control. The fallback is a `FloatingGlassFallback`: `.windowBackground` (the default: window background color and the family hairline) or `.darkStage` (11% white with a 16% white hairline, 50% under Increase Contrast) for white controls over video, or your own fill and hairlines. `.floatingGlassFallback(_:)` sets it for every floating glass control inside a view, including `FloatingBar` and `StatusCapsule`.

```swift
FloatingBar {
    Button("Zoom Out", systemImage: "minus.magnifyingglass", action: zoomOut).buttonStyle(.floatingBar)
    Slider(value: $zoom, in: 0.25...4) { Text("Zoom") }.labelsHidden()
    Button("Zoom In", systemImage: "plus.magnifyingglass", action: zoomIn).buttonStyle(.floatingBar)
} accessory: {
    Button("Zoom to Fit", systemImage: "arrow.up.left.and.arrow.down.right", action: fit)
        .labelStyle(.iconOnly)
        .buttonStyle(.glass)
}

playerStage
    .overlay(alignment: .bottom) { hud }
    .floatingGlassFallback(.darkStage)

FloatingBar(shape: RoundedRectangle(cornerRadius: DMRadius.large, style: .continuous), axis: .vertical) {
    HStack(spacing: 14) { transportButtons }
    HStack(spacing: 12) { elapsed; scrubber; remaining }
}
```

### DropTarget

`.dropTarget(for:action:)` accepts dropped items and draws the family drop outline while they're over the view: a 2.5-point dashed accent line (9 on, 6 off) over a 6% accent fill, inset 12 points. With no `cornerRadius` the outline is a `ConcentricRectangle`, so it follows the window's or card's corners; with one, it uses that radius minus the inset. `filled: false` draws the line with no fill. Pass `isTargeted:` a `Binding<Bool>` to drive the view's own hover reaction while DMKit draws the outline. `.dropTargetOutline(_:)` draws the outline for views that keep their own `dropDestination`. Empty states that take a drop say “Drop <things> to <verb>” and have one `.borderedProminent` button titled exactly like the File menu item.

```swift
emptyState
    .dropTarget(for: URL.self) { urls, _ in model.open(urls) }

@State private var isTargeted = false

dropScreen
    .scaleEffect(isTargeted ? 1.04 : 1)
    .dropTarget(for: URL.self, isTargeted: $isTargeted) { urls, _ in model.open(urls) }
```

### File panels as sheets

`NSSavePanel.present(in:)` (and so `NSOpenPanel`) shows the panel as a sheet on the window, on top of any sheet already showing, and runs it app-modally only when there's no window. `.providesHostingWindow()` at the root of a window's content puts that window in the environment as `\.hostingWindow`; `WindowReader` reports it to a closure instead, on the next turn of the run loop. `WindowReader(timing: .immediate)` reports it synchronously from `viewWillMove(toWindow:)`, before a new window first shows, so a saved frame applies before it appears; that call is inside a view update, so it should change the `NSWindow` and not SwiftUI state.

```swift
@Environment(\.hostingWindow) private var window

let panel = NSSavePanel()
panel.allowedContentTypes = [.png]
guard await panel.present(in: window) == .OK, let url = panel.url else { return }

library.background(WindowReader(timing: .immediate) { window in
    window?.setFrameUsingName("RecipeLibrary")
    window?.setFrameAutosaveName("RecipeLibrary")
})
```

### DockProgress and DockBadge

`DockProgress.shared.show(_:)` draws an accent-colored bar along the foot of the Dock icon; `hide()` restores the plain icon. It redraws at most twice a second and only when the value changes by a hundredth, but a skipped value is drawn when the half second ends and 100% is drawn at once, so the bar never stops short. `DockBadge.shared.show(_:)` and `show(count:)` badge the icon whether or not the app is in front, until the next change or `clear()`. `showWhileInactive(_:)` and `showWhileInactive(count:)` badge it only while the app is in the background and clear it when the app becomes active. An empty label or a zero count clears the badge.

```swift
DockProgress.shared.show(Double(done) / Double(total))
DockProgress.shared.hide()
DockBadge.shared.show("\(done)/\(total)")
DockBadge.shared.showWhileInactive(count: finished)
```

### RecentItems and OpenRecentMenu

`RecentItems` keeps up to 10 recent files (configurable) in user defaults, each with a security-scoped bookmark, newest first. `note(_:)` and `clear()` are mirrored to `NSDocumentController`, which supplies the Dock menu's recent items. Files that no longer exist drop out when the app becomes active, and moved files are followed and re-bookmarked. `OpenRecentMenu` lists them under File › Open Recent with Clear Menu, without icons. Files that share a name get their folder after an em dash (“Clip.mov — Day 2”), with more of the path when the folders match too. Choosing a file that has since gone removes it and beeps. Sandboxed apps call `startAccessingSecurityScopedResource()` on the URL they're handed, or read it inside `url.withSecurityScope { … }`, which starts access, runs the closure and stops access when it returns or throws.

```swift
let recents = RecentItems(key: "recentVideos")

CommandGroup(after: .newItem) {
    Button("Open Video…", action: openVideo).keyboardShortcut("o")
    OpenRecentMenu(recents: recents) { url in open(url) }
}
```

### Tokens

`DMMotion` has three curves: `.snappy` (0.18 s) for hover and selection, `.smooth` (0.3 s) for panels and scrolling, and `.spring` (0.5 s, bounce 0.15) for things joining, leaving or reflowing. Under Reduce Motion each becomes a short ease with no overshoot, and `DMMotion.transition(_:reduceMotion:)` becomes a fade. Use `.dmAnimation(_:value:)` in views and `withDMAnimation(_:_:)` elsewhere. `DMRadius` has `small` (6), `medium` (12) and `large` (20); a shape inset by `padding` inside another uses `DMRadius.inner(outer:padding:)`, which is `outer − padding`. `DMStroke` holds the card fill (4.5%) and hairline (7%, 35% and 1.5 points under Increase Contrast), and `.dmHairline(_:)` draws it. `DMLayout` holds the Settings width (500), inspector padding (14), card spacing and the margin for floating capsules (16).

```swift
tile
    .clipShape(RoundedRectangle(cornerRadius: DMRadius.large, style: .continuous))
    .dmAnimation(.snappy, value: isSelected)

Form { … }
    .formStyle(.grouped)
    .frame(width: DMLayout.settingsWidth)
```

## Previews and tests

Every view has a `#Preview`. `swift test` covers Info.plist parsing and the app-name fallbacks, recent-item pruning and title disambiguation, `withSecurityScope`, typed-value parsing and clamping for the slider and its undo names, the Dock progress throttle, the Dock badge rules, the status countdown and leading images, the radius rule and the glass fallbacks, `WindowReader`'s two timings against a real `NSWindow`, and that the call sites the apps already use still compile.

## License

Copyright (c) 2026 Daniel McCullum.

DMKit is free software: you can redistribute it and/or modify it under the terms of the [GNU General Public License](LICENSE) as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version. It is distributed in the hope that it will be useful, but without any warranty; see the license for details.
