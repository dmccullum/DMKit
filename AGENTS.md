# Adopting DMKit in an app

Instructions for agents replacing an app's own About window, Help menu, toasts, inspector controls, floating bars, panels, Dock progress or Open Recent with DMKit. Read [FAMILY.md](FAMILY.md) first; the rules there decide anything this file doesn't.

## Before you start

- Read the app's own AGENTS.md / CLAUDE.md / README and follow them. Match the app's code style and comment density.
- Work on a branch in the app's worktree, never its main checkout. Don't push, merge or rebase.
- The app must already meet F1 (macOS 26, Swift 6, MainActor default isolation). If it doesn't, do that first, as its own commit.
- Don't edit DMKit from an app task. If a component is missing something, report it with the call site that needs it.

## Adding the package

- SwiftPM apps: `.package(url: "https://github.com/dmccullum/DMKit.git", from: "1.0.0")` and `.product(name: "DMKit", package: "DMKit")` on the app target. Commit `Package.resolved`.
- Xcode apps: add `https://github.com/dmccullum/DMKit.git` (Up to Next Major Version from 1.0.0) and link `DMKit` to the app target. Commit `project.xcworkspace/xcshareddata/swiftpm/Package.resolved`.
- `import DMKit` only in files that use it.

## Replacing local code

One component per commit, deleting the app's own version in the same commit. Name the rule in the subject or body (“Use DMKit's StatusCapsule for notices (F12)”).

| Replace | With |
|---|---|
| Custom About panel or the bare system panel | `AboutScene`, keeping the app's signature moment as its `signature` view, plus `AboutCommands()` in the main scene's `.commands` (AboutScene doesn't add App › About) |
| A dead or partial Help menu | `FamilyHelpCommands` |
| SwiftUI's unnamed Undo/Redo | `UndoCommands` |
| Toasts, banners, notices, write-only `statusMessage` | `.statusCapsule($status)`; failures become alerts titled with what failed |
| Inspector cards and sliders | `InspectorCard`, `InspectorSlider`, `FilledSegments`, `StackedControl` |
| HUDs, zoom bars, trays over content | `FloatingBar` with `.buttonStyle(.floatingBar)` inside |
| Hand-drawn drop outlines | `.dropTarget(for:action:)` or `.dropTargetOutline(_:)` |
| `runModal()` with a window available | `panel.present(in: window)` with `@Environment(\.hostingWindow)` |
| Local Dock tile code | `DockProgress.shared`, `DockBadge.shared` |
| Hand-rolled Open Recent | `RecentItems` and `OpenRecentMenu`, keeping the app's existing defaults key if the stored format matches, or migrating it |

Keep the app's behavior where DMKit doesn't cover it: Accent's activity area stays, Granular's undo coalescing keys stay (call them from `InspectorSlider`'s `commit`), Pluck's video stage stays dark as content.

## Checks

- `swift build` / `xcodebuild … build` and the app's tests after each commit. Report failures verbatim, including ones that were there before.
- Grep the app for leftovers: `runModal(`, `.interactive()` on containers, `systemImage:` inside `Menu`/`CommandMenu`/`.contextMenu`, `Color("AccentColor")`, `.regularMaterial`, fixed `.system(size:)` outside art.
- You can't launch the app. For each change, list the manual check: menu titles and shortcuts, About layout, status timing and hover pause, slider double-click/typing/arrow keys, drop outline, sheets attaching to the right window, Dock bar and badge, Open Recent titles. Include the three accessibility settings (Reduce Motion, Reduce Transparency, Increase Contrast) and both ends of macOS 27's transparency slider for anything with glass.
- End every commit message with the attribution line the session gives you.
